#if os(iOS)
  import EchoUI
  import UIKit

  extension LayoutNow {
    /// Lays out what has changed in Echo's windows, which is nothing in most.
    static let live = LayoutNow(name: "live") {
      for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
        for window in scene.windows {
          window.layoutIfNeeded()
        }
      }
    }
  }
#endif
