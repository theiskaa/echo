import CoreGraphics
import EchoWire

/// Two fingers moving on the picture, from landing to lift: Notification Center's swipe when they land in its band at
/// the right edge, which makes them no pinch; else, once they have moved before spreading, a scroll of the Mac, its
/// first step all they moved; else nothing, as they pinch. Nothing of them goes until the count of fingers has settled
/// at two (``FingerCount``): what they moved meanwhile is kept and goes with their first step, also when they lift
/// before then. A third finger ends what is under way there, a scroll with no coast, and nothing more of these two
/// goes. Every lift ends what is under way and leaves the next two to decide afresh. Pure.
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

  /// How far the fingers spread or close, as a share of their first distance, for a pinch: two fingers scrolling
  /// together drift apart a little, which mustn't zoom the picture. Unmeasured.
  private static let spread: CGFloat = 0.1
  /// How far their middle travels, in points, for a scroll. Unmeasured.
  private static let travel: CGFloat = 10

  /// What they make now.
  private(set) var state = State.idle
  // Whether they pinch, which scrolls nothing, or scroll, which never zooms the picture: decided once while they
  // stay down, by which comes first, the spread or the travel.
  private var pinches: Bool?
  // How far their middle has travelled since they began to move.
  private var travel = CGPoint.zero
  // Whether they swipe for Notification Center once they act: they landed in its band, and didn't pinch first.
  private var fromRightEdge = false

  /// The fingers began to move, having landed in Notification Center's band at the right edge or not: from the band
  /// they never pinch.
  ///
  /// - Parameter rightEdge: Whether they landed in the band.
  mutating func began(rightEdge: Bool) {
    travel = .zero
    state = .idle
    fromRightEdge = rightEdge && pinches != true
    if fromRightEdge {
      pinches = false
    }
  }

  /// The fingers moved by `translation` since the last.
  ///
  /// - Parameters:
  ///   - translation: The movement, in the stage's points.
  ///   - acts: Whether the count of fingers has settled at two; until it has, nothing begins.
  /// - Returns: The steps.
  mutating func moved(by translation: CGPoint, acts: Bool) -> [Step] {
    travel = CGPoint(x: travel.x + translation.x, y: travel.y + translation.y)
    switch state {
    case .swipe:
      return [.swipeMoved(travel)]
    case .scrolling:
      return [.scroll(translation, .changed)]
    case .idle:
      return acts ? begun() : []
    case .ended:
      return []
    }
  }

  /// The fingers spread or closed: whether the pinch zooms the picture, as they spread before they moved.
  ///
  /// - Parameter scale: How far, as a share of their first distance.
  /// - Returns: Whether it does.
  mutating func pinched(_ scale: CGFloat) -> Bool {
    if pinches == nil, abs(scale - 1) >= Self.spread {
      pinches = true
    }
    return pinches == true
  }

  /// The fingers began to pan the picture before they spread: they never pinch while they stay down.
  mutating func panned() {
    if pinches == nil {
      pinches = false
    }
  }

  /// The pinch ended.
  mutating func pinchEnded() {
    pinches = nil
  }

  /// A third finger landed: nothing more of these two goes.
  ///
  /// - Returns: The steps: the swipe or the scroll under way ends, the scroll where it is, to coast nowhere.
  mutating func thirdFinger() -> [Step] {
    defer { state = .ended }
    return ended(cancelled: false)
  }

  /// The fingers lifted, or their pan was cancelled or failed.
  ///
  /// - Parameters:
  ///   - cancelled: Whether it was cancelled or failed rather than lifted.
  ///   - acts: Whether the count of fingers is theirs; fingers that moved and lifted before it settled begin and end
  ///     what they made as they lift, so a quick flick isn't lost.
  /// - Returns: The steps: the swipe or the scroll under way ends.
  mutating func lifted(cancelled: Bool, acts: Bool) -> [Step] {
    defer {
      state = .idle
      travel = .zero
      fromRightEdge = false
      pinches = nil
    }
    let late = state == .idle && acts && !cancelled ? begun() : []
    return late + ended(cancelled: cancelled)
  }

  // What the fingers begin, their count settled: Notification Center's swipe from its band, else a scroll once they
  // have travelled before spreading, its first step all they moved.
  private mutating func begun() -> [Step] {
    if fromRightEdge {
      state = .swipe
      return [.swipeBegan, .swipeMoved(travel)]
    }
    if pinches == nil, hypot(travel.x, travel.y) >= Self.travel {
      pinches = false
    }
    guard pinches == false else {
      return []
    }
    state = .scrolling
    return [.scroll(travel, .began)]
  }

  // The swipe or the scroll under way ends.
  private func ended(cancelled: Bool) -> [Step] {
    switch state {
    case .swipe: [.swipeEnded]
    case .scrolling: [.scroll(.zero, cancelled ? .cancelled : .ended)]
    case .idle, .ended: []
    }
  }
}
