import CoreGraphics
import EchoWire

/// A trackpad's two-finger scroll begun while the key chosen for it (``SwipeKey``) is held alone, taken as one of the
/// Mac trackpad's three-finger swipes, which iPadOS keeps for itself: ``SystemSwipe`` decides its one action from its
/// whole travel, as it does three fingers' on the glass. The whole scroll is the swipe's, from its start to its lift,
/// and its lift doesn't coast, so none of it scrolls the Mac: a scroll sent can't be taken back once its travel shows a
/// swipe, and one held back until then would jump late. A scroll begun without the key stays a scroll, whatever is
/// pressed as it moves. Pure.
nonisolated struct KeySwipe {
  /// Whether the scroll under way, or the last one, is a swipe.
  private(set) var isSwiping = false
  // How far the swipe has moved since it began, in the scroll's points.
  private var travel = CGPoint.zero

  /// A scroll began: a swipe when the chosen key is held with no other modifier, as ⌃⇧ or ⌥⌘ with a scroll mean
  /// something of their own in the Mac's apps.
  ///
  /// - Parameters:
  ///   - held: The modifiers held on the keyboard as it began.
  ///   - key: The key chosen for the swipes.
  /// - Returns: Whether it is a swipe.
  mutating func began(holding held: Modifiers, key: SwipeKey) -> Bool {
    isSwiping = key.modifier.map { held.intersection(.chord) == $0 } ?? false
    travel = .zero
    return isSwiping
  }

  /// The swipe moved.
  ///
  /// - Parameter step: Its movement since the last, in the scroll's points.
  /// - Returns: Its whole travel since it began.
  mutating func moved(by step: CGPoint) -> CGPoint {
    travel.x += step.x
    travel.y += step.y
    return travel
  }
}
