#if os(iOS)
  import UIKit

  /// Keeps iOS's swipe back while a page's bar is hidden. iOS turns the swipe off then, as Back is the bar's, but
  /// beside a picture at the page's whole height the rail has Back. It stands in for the swipe's own delegate, which
  /// says so, and gives the swipe back to it as the bar shows.
  @MainActor
  final class SwipeBackKeeper: NSObject, UIGestureRecognizerDelegate {
    // The navigation whose swipe it keeps, and the swipe's own delegate.
    private weak var navigation: UINavigationController?
    private weak var system: (any UIGestureRecognizerDelegate)?

    isolated deinit {
      keep(nil)
    }

    /// Keeps a navigation's swipe back, and lets go of the one it kept before. A swipe never goes without a delegate,
    /// as it would then go back from a navigation's first page.
    ///
    /// - Parameter navigation: The navigation whose bar is hidden; nil for none.
    func keep(_ navigation: UINavigationController?) {
      guard navigation !== self.navigation else {
        return
      }
      // Its delegate, held weakly, reads nil already as this goes.
      if let kept = self.navigation?.interactiveContentPopGestureRecognizer,
        kept.delegate == nil || kept.delegate === self
      {
        kept.delegate = system
      }
      self.navigation = navigation
      let swipe = navigation?.interactiveContentPopGestureRecognizer
      // Another stage's may still stand in for it, as one visit's stage goes and the next one's comes.
      system = (swipe?.delegate as? SwipeBackKeeper)?.system ?? swipe?.delegate
      swipe?.delegate = self
    }

    /// The swipe begins with a page behind to go back to, and not while a page is still on its way in or out.
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      gestureRecognizer.swipesBack && navigation?.transitionCoordinator == nil
    }
  }
#endif
