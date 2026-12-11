import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// The window's root: it makes the controller once, hands it the scene's phases, and draws what it says, with the
/// visit's stage as its picture. Through the scene's bridge it tells the window's content whether the window fills
/// its screen, which hides the status bar while a picture shows in a window that does, and how far up its foot Echo's
/// own keyboard reaches, which the keys row stands on, moving as the keyboard does; and it gives the scene its title;
/// it gives the menu bar its items, and Settings the view that takes a new control shortcut's keys. While the person
/// resizes the window by hand, the stage tells the Mac nothing. A debug build launched as a sample (``SampleLaunch``)
/// draws it instead and makes no controller, so it reads no key and dials nothing.
struct MobileRoot: View {
  /// The kind of device it runs on.
  let kind: DeviceKind
  // Made as the window first shows rather than each time SwiftUI makes this view, so the key is read once.
  @State private var controller: MobileController?
  // Whether the window fills its screen, as the scene last said, and not before it has.
  @State private var fillsScreen = false
  // The scene's phase, as the scene last said, for a controller made after it did.
  @State private var phase = ScenePhase.active
  // How far up the window's foot Echo's own keyboard reaches, as the scene last said.
  @State private var keyboardRoom: CGFloat = 0
  #if DEBUG && os(iOS)
    // A sample's live stage, made once as it first shows, and kept here, as the stage holds its pane weakly.
    @State private var samplePane: StagePane?
  #endif

  var body: some View {
    content
      .environment(\.windowFillsScreen, fillsScreen)
      .environment(\.keyboardRoom, keyboardRoom)
      .environment(\.keyInk, KeyInkMeasure(name: "font", measure: KeyInkReader.of))
      .environment(controller?.stage?.pane.input.beat)
      #if os(iOS)
        .background {
          SceneBridge(title: controller?.sceneTitle) {
            fillsScreen = $0
          } phase: {
            phase = $0
            controller?.enter($0)
          } keyboard: { room, duration in
            withAnimation(.easeOut(duration: duration)) {
              keyboardRoom = room
            }
          }
        }
      #endif
  }

  @ViewBuilder private var content: some View {
    #if DEBUG
      if let sample = SampleLaunch.current {
        MobileGallery(
          name: sample.name,
          width: sample.width,
          compact: sample.compact,
          screen: sample.screen.map { $0 == "black" ? Color.black : Color.white },
          shape: sample.shape,
          stage: sampleStage
        ) { room in
          #if os(iOS)
            samplePane?.room(room)
          #endif
        }
        #if os(iOS)
          .background(alignment: .topLeading) {
            if sample.keyboard == "YES" {
              KeyboardProbe()
            }
          }
          .task {
            if sample.keyboard == "other" {
              ForeignKeyboard.comesUp()
            }
            if samplePane == nil, let pointing = sample.stage.flatMap(TouchMode.init(rawValue:)) {
              samplePane = StageSample.pane(pointing: pointing, shape: sample.shape)
            }
          }
        #endif
      } else {
        window
      }
    #else
      window
    #endif
  }

  // A sample's live stage over its picture, where the launch asked for one.
  @ViewBuilder private var sampleStage: some View {
    #if DEBUG && os(iOS)
      if let samplePane {
        StagePicture(pane: samplePane)
      }
    #endif
  }

  private var window: some View {
    ZStack {
      if let controller {
        MobileMainView(state: controller.state, send: controller.send) {
          #if os(iOS)
            // Hosted from the start, so its size is known before the first picture comes.
            if let pane = controller.stage?.pane {
              StagePicture(pane: pane)
            }
          #endif
        } recorder: {
          #if os(iOS)
            ShortcutResponder(recorder: controller.recorder)
          #endif
        }
        .focusedSceneValue(\.mobileMenu, MobileMenu(state: controller.menu, send: controller.send))
        #if os(iOS)
          .onInteractiveResizeChange { controller.stage?.pane.resizing($0) }
        #endif
      } else {
        Color.clear
      }
    }
    .task {
      guard controller == nil else {
        return
      }
      let made = Self.controller(kind: kind)
      controller = made
      made?.enter(phase)
    }
  }

  // This device's key and paired Macs, the look for Macs on this network, and the person's choices, over the app's
  // own seams. iOS can't list Tailscale's devices, so the tailnet lists none. Off iOS, where only tests build this,
  // there is none.
  private static func controller(kind: DeviceKind) -> MobileController? {
    #if os(iOS)
      let preferences = MobilePreferences(.standard)
      var seams = MobileSeams.live
      #if DEBUG
        // A launch that pins a saving step holds it whatever the device says (``SavingPin``).
        if let pin = SavingPin.current {
          seams.signals = pin.signals
        }
      #endif
      return MobileController(
        device: Result { () throws(LinkError) in try ThisDevice.keychain(name: preferences.shownName) },
        kind: kind,
        search: MacSearch(nearby: .live(skipping: nil), tailnet: Tailnet(macs: { [] })),
        preferences: preferences,
        seams: seams
      )
    #else
      nil
    #endif
  }
}
