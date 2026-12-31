#if os(iOS)
  import EchoUI
  import UIKit

  /// iOS's swipe back, and iPadOS's swipe for the list of Macs, kept to where no finger is the Mac's or the picture's.
  extension StageView {
    /// Puts a guard of iOS's swipe back on the window the stage is in, made anew, as one iOS lost a finger of may
    /// never begin again.
    func guardSwipeBack() {
      if let last = swipeBackGuard {
        last.view?.removeGestureRecognizer(last)
      }
      guard let window else {
        return
      }
      let made = SwipeBackGuard { [weak self] in self?.holdsSwipeBack($0) ?? false }
      window.addGestureRecognizer(made)
      swipeBackGuard = made
    }

    // Whether a finger that lands on the page never swipes back, as the visit stands now.
    private func holdsSwipeBack(_ finger: UITouch) -> Bool {
      guard let pane else {
        return false
      }
      return StageRules.holdsSwipeBack(
        from: finger.location(in: nil).x,
        zoomed: pane.zoom != .fit,
        controlling: pane.input.controlling,
        covered: pane.input.covered,
        dragging: pane.input.padHolds,
        fills: fills
      )
    }

    /// Beside the rail, which has Back, the page's bar is hidden, and iOS would turn its swipe back off with it. In
    /// full screen it stays off, and so does the one that brings the list of Macs in: the left edge brings Echo's keys.
    func keepSwipeBack() {
      swipeBackKeeper.keep(besideRail && !fills && window != nil ? navigation : nil)
      sidebarSwipeHold.hold(fills && window != nil ? split : nil)
    }
  }
#endif
