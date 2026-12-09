import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// The window's root: it makes the controller once, hands it the scene's phases, and draws what it says, with the
/// visit's stage as its picture. The scene keeps the person's choice, so a window iOS makes again opens on the page
/// chosen in the one it let go. It reads from the scene whether the window fills its screen and tells the window's
/// content, which hides the status bar while a picture shows in a window that does. A debug build launched with
/// `-sample <name>` draws that sample state instead and makes no controller, so it reads no key and dials nothing.
struct MobileRoot: View {
  // Made as the window first shows rather than each time SwiftUI makes this view, so the key is read once.
  @State private var controller: MobileController?
  // Whether the window fills its screen, as the scene last said, and not before it has.
  @State private var fillsScreen = false
  // The person's choice, kept with the scene and given to the controller a window made again starts with.
  @SceneStorage("choice") private var kept = MobileChoice()
  @Environment(\.scenePhase) private var phase

  #if DEBUG
    // Read from the launch's arguments alone, so nothing kept in the defaults can turn the app into a sample.
    private static let sample =
      UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["sample"] as? String
  #endif

  var body: some View {
    content
      .environment(\.windowFillsScreen, fillsScreen)
      #if os(iOS)
        .background {
          SceneFillReader { fillsScreen = $0 }
        }
      #endif
  }

  @ViewBuilder private var content: some View {
    #if DEBUG
      if let sample = Self.sample {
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
            if let visit = controller.visit {
              StagePicture(visit: visit)
            }
          #endif
        }
        .onChange(of: controller.choice) {
          kept = controller.choice
        }
      } else {
        Color.clear
      }
    }
    .task {
      guard controller == nil else {
        return
      }
      let made = Self.controller(choice: kept)
      controller = made
      made.enter(phase)
    }
    .onChange(of: phase) {
      controller?.enter(phase)
    }
  }

  // This iPad's key and paired Macs, the look for Macs on this network, the person's choices, and the choice the scene
  // kept. iOS can't list Tailscale's devices, so the tailnet lists none.
  private static func controller(choice: MobileChoice) -> MobileController {
    let preferences = MobilePreferences()
    return MobileController(
      device: Result { () throws(LinkError) in try ThisIPad.keychain(name: preferences.shownName) },
      search: MacSearch(nearby: .live(skipping: nil), tailnet: Tailnet(macs: { [] })),
      preferences: preferences,
      choice: choice
    )
  }
}
