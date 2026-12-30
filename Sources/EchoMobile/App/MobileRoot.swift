import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import SwiftUI

/// The window's root: it makes the controller once, hands it the scene's phases, and draws what it says, with the
/// visit's stage as its picture and the stage's small still of it for the home's card. Through the scene's bridge it
/// tells the window's content whether the window fills its screen, which hides the status bar while a picture shows
/// in a window that does, and how far up its foot Echo's own keyboard reaches, which the keys row stands on, moving
/// as the keyboard does; and it gives the scene its title; it gives the menu bar its items, and Settings the view
/// that takes a new control shortcut's keys. While the person resizes the window by hand, the stage tells the Mac
/// nothing. Its bar stays across its top (``BarOnTop``). The scan sheet holds the device's camera, which runs as the
/// controller says and hands it each code read. A debug build launched as a sample draws it instead
/// (``SampleRoot``), and one launched to scan with no camera stands a stand-in where the camera is, which reads the
/// launch's text (``ScanPin``). What the launch asks for once, the first window takes from the app's configuration; so
/// it does the splash, whose ground is there from the first frame, before the controller is.
struct MobileRoot: View {
  /// The kind of device it runs on.
  let kind: DeviceKind
  /// The audio session the app's speakers share, made once for the app's life.
  let speakers: SpeakerSession
  /// The time iOS gives the app in the background, made once for the app's life.
  let time: BackgroundTime
  /// The device's battery monitoring, made once for the app's life.
  let battery: BatteryWatch
  /// What the app read of its bundle and its launch, once for the app's life.
  @Binding var configuration: MobileConfiguration
  // Made as the window first shows rather than each time SwiftUI makes this view, so the key is read once.
  @State private var controller: MobileController?
  // Whether the window fills its screen, as the scene last said, and not before it has.
  @State private var fillsScreen = false
  // The scene's phase, as the scene last said, for a controller made after it did.
  @State private var phase = ScenePhase.active
  // How far up the window's foot Echo's own keyboard reaches, as the scene last said.
  @State private var keyboardRoom: CGFloat = 0
  // The animation Echo's own keyboard last moved on, as the scene last said.
  @State private var keyboardMotion: Animation?
  // Where the splash is once the controller is made and says; before that it is held, in a launch's first window.
  @State private var splash: SplashRun?

  var body: some View {
    content
      .modifier(BarOnTop())
      .environment(\.windowFillsScreen, fillsScreen)
      .environment(\.keyboardRoom, keyboardRoom)
      .environment(\.keyboardMotion, keyboardMotion)
      .environment(\.keyInk, KeyInkMeasure(name: "font", measure: KeyInkReader.of))
      .environment(controller?.stage?.pane.input.beat)
      .environment(controller?.stage?.talk.beat)
      .environment(\.talkTouch, controller?.stage?.talk.touch)
      .environment(controller?.stage?.windows.pictures)
      #if os(iOS)
        .environment(\.layoutNow, .live)
        .background {
          SceneBridge(title: controller?.sceneTitle) {
            fillsScreen = $0
          } phase: {
            phase = $0
            controller?.enter($0)
          } keyboard: { room, duration, animation in
            keyboardMotion = animation
            controller?.keyboard(moves: duration)
            withAnimation(animation) {
              keyboardRoom = room
            }
          } hardwareKeyboard: {
            controller?.keyboard(attached: $0)
          } floating: {
            controller?.keyboard(floatsOver: $0)
          }
        }
      #endif
  }

  @ViewBuilder private var content: some View {
    #if DEBUG && os(iOS)
      if let sample = configuration.sample {
        SampleRoot(sample: sample, kind: kind)
      } else {
        window
      }
    #else
      window
    #endif
  }

  private var window: some View {
    ZStack {
      if let controller {
        let state = controller.state
        MobileMainView(state: state, send: controller.send, look: controller.pulled) {
          #if os(iOS)
            // Hosted from the start, so its size is known before the first picture comes.
            if let pane = controller.stage?.pane {
              StagePicture(pane: pane, controlling: StagePicture.rings(state.picture?.chrome))
            }
          #endif
        } recorder: {
          #if os(iOS)
            ShortcutResponder(recorder: controller.recorder)
          #endif
        } camera: {
          #if os(iOS)
            camera(of: controller)
          #endif
        } live: {
          #if os(iOS)
            if let pane = controller.stage?.pane {
              LiveStillView(still: pane.still)
            }
          #endif
        }
        .environment(\.livePinch, controller.stage?.pane.livePinch)
        .environment(\.fullScreenPull, controller.stage?.pane.pull)
        .modifier(KeyRowSliding())
        .modifier(WindowMenu(menu: MobileMenu(state: controller.menu, send: controller.send)))
        #if os(iOS)
          .onInteractiveResizeChange { controller.stage?.pane.resizing($0) }
          .modifier(
            FilePicking(isPresented: controller.picking == .files) {
              controller.picked($0)
            } failed: {
              controller.pickFailed()
            }
          )
          .modifier(PhotoPicking(isPresented: controller.picking == .photos) { controller.picked($0) })
        #endif
      } else {
        Color.clear
      }
    }
    .splash(splash ?? (configuration.splash == nil ? SplashRun.none : .held)) {
      controller?.isUnderSplash = false
    }
    .task {
      guard controller == nil else {
        return
      }
      #if DEBUG && os(iOS)
        // A launch that checks the speaker alone does so as its first window shows (``SpeakerProbeLaunch``).
        if let probe = configuration.speakerProbe.take() {
          probe.start(sharing: speakers)
        }
      #endif
      let made = Self.controller(
        kind: kind,
        speakers: speakers,
        time: time,
        battery: battery,
        configuration: configuration
      )
      controller = made
      let plays = configuration.splash.take() == true && made?.comesBack != true
      splash = plays ? .runs : SplashRun.none
      made?.isUnderSplash = plays
      #if DEBUG
        // A launch that asks for a Mac hands its ask before the scene's phase, as one from outside the window comes,
        // and once: a scene made again later in the launch asks for nothing (``GlancePin``).
        if let pin = configuration.glance.take() {
          made?.glance(pin.ask)
        }
      #endif
      made?.enter(phase)
      #if DEBUG
        if configuration.scan?.text != nil {
          made?.send(.scan(.open))
        }
      #endif
    }
  }

  #if os(iOS)
    // The scan sheet's camera, which hands the controller each code it reads; in a debug build launched to scan with
    // no camera, a stand-in that reads the launch's text once as it shows.
    @ViewBuilder
    private func camera(of controller: MobileController) -> some View {
      #if DEBUG
        if let text = configuration.scan?.text {
          ScanStandIn()
            .task { controller.send(.scan(.read(HiddenText(text)))) }
        } else {
          liveCamera(of: controller)
        }
      #else
        liveCamera(of: controller)
      #endif
    }

    // The device's camera, which runs as the controller says, and tells it each code read and when it can't scan or is
    // taken away.
    private func liveCamera(of controller: MobileController) -> some View {
      ScanCameraView(runs: controller.scan.cameraRuns) {
        controller.send(.scan(.read(HiddenText($0))))
      } failed: {
        controller.send(.scan(.failed))
      } interrupted: {
        controller.send(.scan(.interrupted($0)))
      }
    }
  #endif

  // This device's key and paired Macs, the look for Macs on this network, and the person's choices, over the app's
  // own seams. iOS can't list Tailscale's devices, so the tailnet is the Macs the paired Macs handed over, asked while
  // a tunnel is up. Off iOS, where only tests build this, there is none.
  private static func controller(
    kind: DeviceKind,
    speakers: SpeakerSession,
    time: BackgroundTime,
    battery: BatteryWatch,
    configuration: MobileConfiguration
  ) -> MobileController? {
    #if os(iOS)
      let preferences = MobilePreferences(.standard, kind: kind)
      var seams = MobileSeams.live(speakers: speakers, time: time, battery: battery, version: configuration.version)
      #if DEBUG
        // A launch that pins a saving step holds it whatever the device says (``SavingPin``).
        if let pin = configuration.saving {
          seams.signals = pin.signals
        }
        // A launch that scans with no camera, or holds a read, does so whatever the device has (``ScanPin``).
        if let pin = configuration.scan {
          seams.scanHold = pin.hold
          if pin.text != nil {
            seams.camera = ScanPin.camera
          }
        }
      #endif
      return MobileController(
        device: Result { () throws(LinkError) in try ThisDevice.keychain() },
        kind: kind,
        search: MacSearch(
          nearby: .live(skipping: nil),
          tailnet: .kept(in: preferences, now: seams.now),
          tunnel: seams.tunnel
        ),
        preferences: preferences,
        seams: seams
      )
    #else
      nil
    #endif
  }
}
