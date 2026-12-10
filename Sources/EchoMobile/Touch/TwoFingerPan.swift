import CoreGraphics
import EchoWire

/// Two fingers moving on the picture, from landing to lift: Notification Center's swipe when they land in its band at
/// the right edge, which makes them no pinch; else, once they have moved before spreading (``TwoFingerRule``), a scroll
/// of the Mac, its first step all they moved; else nothing, as they pinch. A third finger ends a scroll there, and
/// nothing more of these two goes. Every lift ends what is under way and leaves the next two to decide afresh. Pure.
nonisolated struct TwoFingerPan {
  /// What the two fingers make now.
  enum State: Equatable {
    /// Nothing yet: they haven't moved far enough, or they pinch.
    case idle
    /// Notification Center's swipe.
    case swipe
    /// A scroll of the Mac.
    case scrolling
    /// A scroll a third finger ended.
    case ended
  }

  /// What goes, as the fingers move.
  enum Step: Equatable {
    /// Notification Center's swipe began.
    case swipeBegan
    /// The swipe's fingers have travelled this far since they landed, in the stage's points.
    case swipeMoved(CGPoint)
    /// The swipe ended.
    case swipeEnded
    /// The Mac scrolls this far, in the stage's points, in this phase.
    case scroll(CGPoint, ScrollPhase)
  }

  /// What they make now.
  private(set) var state = State.idle
  private var rule = TwoFingerRule()
  // How far their middle has travelled since they began to move.
  private var travel = CGPoint.zero

  /// The fingers began to move, having landed in Notification Center's band at the right edge or not.
  ///
  /// - Parameter rightEdge: Whether they landed in the band.
  /// - Returns: The steps.
  mutating func began(rightEdge: Bool) -> [Step] {
    travel = .zero
    guard rightEdge, rule.kind != .pinch else {
      state = .idle
      return []
    }
    state = .swipe
    rule.decide(.scroll)
    return [.swipeBegan]
  }

  /// The fingers moved by `translation` since the last.
  ///
  /// - Parameter translation: The movement, in the stage's points.
  /// - Returns: The steps.
  mutating func moved(by translation: CGPoint) -> [Step] {
    travel = CGPoint(x: travel.x + translation.x, y: travel.y + translation.y)
    switch state {
    case .swipe:
      return [.swipeMoved(travel)]
    case .scrolling:
      return [.scroll(translation, .changed)]
    case .idle:
      guard rule.moved(travel) == .scroll else {
        return []
      }
      state = .scrolling
      return [.scroll(travel, .began)]
    case .ended:
      return []
    }
  }

  /// The fingers spread or closed: whether the pinch switches the scale, as they spread before they moved.
  ///
  /// - Parameter scale: How far, as a share of their first distance.
  /// - Returns: Whether it does.
  mutating func pinched(_ scale: CGFloat) -> Bool {
    rule.pinched(scale) == .pinch
  }

  /// The pinch ended.
  mutating func pinchEnded() {
    rule.lifted()
  }

  /// A third finger landed.
  ///
  /// - Returns: The steps: a scroll under way ends, with no coast.
  mutating func thirdFinger() -> [Step] {
    guard state == .scrolling else {
      return []
    }
    state = .ended
    return [.scroll(.zero, .ended)]
  }

  /// The fingers lifted, or their pan was cancelled or failed.
  ///
  /// - Parameter cancelled: Whether it was cancelled or failed rather than lifted.
  /// - Returns: The steps: the swipe or the scroll under way ends.
  mutating func lifted(cancelled: Bool) -> [Step] {
    defer {
      state = .idle
      travel = .zero
      rule.lifted()
    }
    switch state {
    case .swipe:
      return [.swipeEnded]
    case .scrolling:
      return [.scroll(.zero, cancelled ? .cancelled : .ended)]
    case .idle, .ended:
      return []
    }
  }
}
