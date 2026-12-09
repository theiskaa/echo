import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// The window's root: it makes the controller once, hands it the scene's phases, and draws what it says, with the
/// visit's stage as its picture. It reads from the scene whether the window fills its screen and tells the window's
/// content, which hides the status bar while a picture shows in a window that does, gives the scene its title, and
/// gives the menu bar its items. While the person resizes the window by hand, the stage tells the Mac nothing. A
/// debug build launched with `-sample <name>` draws that sample state instead and makes no controller, so it reads no
/// key and dials nothing; with `-width <points>` too it draws the sample that wide, as in a narrower window, and one
/// column wide with `-compact YES` as well.
struct MobileRoot: View {
  // Made as the window first shows rather than each time SwiftUI makes this view, so the key is read once.
  @State private var controller: MobileController?
  // Whether the window fills its screen, as the scene last said, and not before it has.
  @State private var fillsScreen = false
  @Environment(\.scenePhase) private var phase

  #if DEBUG
    // Read from the launch's arguments alone, so nothing kept in the defaults can turn the app into a sample.
    private static let sample =
      UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["sample"] as? String
    private static let sampleWidth =
      (UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["width"] as? String)
      .flatMap(Double.init)
      .map { CGFloat($0) }
    private static let sampleCompact =
      UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["compact"] as? String == "YES"
  #endif

  var body: some View {
    content
      .environment(\.windowFillsScreen, fillsScreen)
      #if os(iOS)
        .background {
          SceneFillReader { fillsScreen = $0 }
        }
        .background {
          SceneTitle(title: controller?.sceneTitle)
        }
      #endif
  }

  @ViewBuilder private var content: some View {
    #if DEBUG
      if let sample = Self.sample, let width = Self.sampleWidth {
        MobileGallery(name: sample)
          .frame(width: width)
          .environment(\.horizontalSizeClass, Self.sampleCompact ? .compact : .regular)
      } else if let sample = Self.sample {
        MobileGallery(name: sample)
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
        MobileMainView(state: controller.state, send: controller.send) {
          #if os(iOS)
            if let pane = controller.stage?.pane {
              // Hosted from the start, so its size is known before the first picture comes.
              let chrome = controller.state.picture?.chrome
              StagePicture(
                layer: pane.metalLayer,
                scale: pane.scale,
                display: pane.shape,
                label: chrome.map { MobileWords.screen(of: $0.name) } ?? "",
                value: chrome?.status ?? "",
                resized: pane.resize
              )
            }
          #endif
        }
        .focusedSceneValue(\.mobileMenu, MobileMenu(state: controller.menu, send: controller.send))
        #if os(iOS)
          .onInteractiveResizeChange { resizing in
            if resizing {
              controller.stage?.pane.hold(.resizing)
            } else {
              controller.stage?.pane.release(.resizing)
            }
          }
        #endif
      } else {
        Color.clear
      }
    }
    .task {
      guard controller == nil else {
        return
      }
      let made = Self.controller()
      controller = made
      made.enter(phase)
    }
    .onChange(of: phase) {
      controller?.enter(phase)
    }
  }

  // This iPad's key and paired Macs, the look for Macs on this network, and the person's choices. iOS can't list
  // Tailscale's devices, so the tailnet lists none.
  private static func controller() -> MobileController {
    let preferences = MobilePreferences()
    return MobileController(
      device: Result { () throws(LinkError) in try ThisIPad.keychain(name: preferences.shownName) },
      search: MacSearch(nearby: .live(skipping: nil), tailnet: Tailnet(macs: { [] })),
      preferences: preferences
    )
  }
}
