import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// The window's root: it makes the controller once, hands it the scene's phases, and draws what it says, with the
/// visit's stage as its picture.
struct MobileRoot: View {
  // Made as the window first shows rather than each time SwiftUI makes this view, so the key is read once.
  @State private var controller: MobileController?
  @Environment(\.scenePhase) private var phase

  var body: some View {
    ZStack {
      if let controller {
        MobileMainView(state: controller.state, send: controller.send) {
          #if os(iOS)
            if let visit = controller.visit {
              StagePicture(visit: visit)
            }
          #endif
        }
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
