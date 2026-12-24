#if os(iOS)
  import UIKit

  extension UIViewController {
    /// The slide a page goes away on, while a navigation at or under it makes one; nil for a page that comes in and for
    /// a sheet.
    var leavingSlide: (any UIViewControllerTransitionCoordinator)? {
      if let navigation = self as? UINavigationController,
        let slide = navigation.transitionCoordinator,
        let page = slide.viewController(forKey: .from),
        let next = slide.viewController(forKey: .to),
        !navigation.viewControllers.contains(page),
        navigation.viewControllers.contains(next)
      {
        return slide
      }
      for child in children {
        if let slide = child.leavingSlide {
          return slide
        }
      }
      return nil
    }
  }
#endif
