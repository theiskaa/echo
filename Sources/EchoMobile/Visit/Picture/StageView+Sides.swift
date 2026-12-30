#if os(iOS)
  import EchoUI
  import UIKit

  extension StageView {
    /// The side a pan swipes at, as it would begin: none while a drag holds the Mac's button or the finger steps the
    /// Mac's switcher, which it goes on with.
    ///
    /// - Parameter pan: The pan.
    /// - Returns: The side; nil for a finger that is the Mac's.
    func side(_ pan: UIPanGestureRecognizer) -> StageStand.Side? {
      guard fills, let pane, !pane.input.padHolds, fingers.landing.stroke != .switcher else {
        return nil
      }
      let moved = pan.translation(in: self)
      return SideSwipe.side(
        from: pan.location(in: self).x - moved.x,
        moved: moved,
        width: bounds.width,
        swipes: pane.swipes,
        reach: { pane.pull.travel[$0] ?? .zero }
      )
    }

    /// One finger's swipe at a side of full screen: what the side brings follows the finger, and as it lifts goes on
    /// to its place or back out of sight. Nothing of the finger goes to the Mac from here on.
    ///
    /// - Parameter pan: Its pan.
    @objc func sideSwiped(_ pan: UIPanGestureRecognizer) {
      guard let pane else {
        return
      }
      let pull = pane.pull
      if pan.state == .began, let side = side(pan) {
        fingers.maySwipeSide = false
        holdMark.cancel()
        cutPad()
        pull.side = side
      }
      guard let side = pull.side else {
        return
      }
      let isOut = pane.swipes[side] == .slides(isOut: true)
      pull.inward = SideSwipe.inward(pan.translation(in: self).x, at: side)
      switch pan.state {
      case .ended:
        let speed = SideSwipe.inward(pan.velocity(in: self).x, at: side)
        let travel = pull.travel[side] ?? SideSwipe.acts
        let stands = SideSwipe.stands(inward: pull.inward, speed: speed, isOut: isOut, travel: travel)
        // Told in the same turn the finger lets go, so the side never stands nowhere between the two.
        if stands != isOut {
          pane.events.slid(side, stands)
        }
        pull.side = nil
      case .cancelled, .failed:
        pull.side = nil
      default:
        break
      }
    }

    /// The Mac was touched in full screen, by a finger, the Pencil or a pointer's button, so what the sides brought may
    /// go; a finger that lands where it may still swipe at a side says so only as it lifts, having done something else.
    ///
    /// - Parameter landing: Where a finger landed, on the stage; nil for anything else.
    func macTouched(at landing: CGPoint? = nil) {
      guard fills, let pane else {
        return
      }
      if let landing, SideSwipe.mayBegin(at: landing.x, width: bounds.width, swipes: pane.swipes) {
        fingers.maySwipeSide = true
      } else {
        pane.events.touched()
      }
    }

    /// Every finger lifted: one that landed at a side and never swiped at it touched the Mac.
    func sideFingersLifted() {
      if fingers.maySwipeSide {
        fingers.maySwipeSide = false
        pane?.events.touched()
      }
    }
  }
#endif
