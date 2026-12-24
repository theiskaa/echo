#if os(iOS)
  import UIKit

  extension UINavigationController {
    /// Whether a page stands behind the one in front, to go back to.
    var hasPageBehind: Bool {
      viewControllers.count > 1
    }
  }
#endif
