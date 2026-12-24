#if os(iOS)
  import EchoUI
  import UIKit

  extension LayoutNow {
    /// Lays out what has changed in every window Echo has, the keyboard's among them, which is nothing in most.
    static let live = LayoutNow(name: "live") {
      for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
        for window in scene.windows {
          window.layoutIfNeeded()
        }
      }
    }
  }
#endif
