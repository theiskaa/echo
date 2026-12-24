#if os(iOS)
  import UIKit

  extension UIGestureRecognizer {
    /// Whether it is iOS's swipe back, from the window's edge or from anywhere on the page, with a page behind to go
    /// back to: a navigation puts both on its own view.
    var swipesBack: Bool {
      guard let navigation = view?.next as? UINavigationController, navigation.hasPageBehind else {
        return false
      }
      return self === navigation.interactivePopGestureRecognizer
        || self === navigation.interactiveContentPopGestureRecognizer
    }
  }
#endif
