#if os(iOS)
  import UIKit

  /// The scroll view the picture pans in past Fit. A finger that comes in from the window's edge is iOS's swipe back
  /// while a page stands behind, as anywhere else on the page, so the pan leaves that finger alone; a trackpad's
  /// scroll, which no finger on the glass makes, always pans.
  final class PictureScroller: UIScrollView {
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      let begins = super.gestureRecognizerShouldBegin(gestureRecognizer)
      guard begins, gestureRecognizer === panGestureRecognizer, panGestureRecognizer.numberOfTouches > 0 else {
        return begins
      }
      let moved = panGestureRecognizer.translation(in: nil)
      let landing = panGestureRecognizer.location(in: nil).x - moved.x
      return !(StageRules.swipesBack(from: landing, moved: moved) && navigation?.hasPageBehind == true)
    }
  }
#endif
