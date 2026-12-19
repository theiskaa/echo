import CoreGraphics
import EchoWire

/// What a trackpad's two-finger scroll is, decided as it begins and kept to its lift: the Mac's scroll; one of the Mac
/// trackpad's three-finger swipes, which iPadOS keeps for itself, when it begins with the key chosen for them
/// (``SwipeKey``) held on the keyboard and no other modifier down, on the keyboard, latched on the keys row or held on
/// the Mac; or nothing, when it begins off the picture, over the room a zoom leaves beside it, where the Mac has no
/// pointer to scroll under. ``SystemSwipe`` decides a swipe's one action from its whole travel, as it does three
/// fingers' on the glass. A swipe's whole scroll is its own and its lift doesn't coast, so none of it scrolls the Mac:
/// a scroll sent can't be taken back once its travel shows a swipe, and one held back until then would jump late. A
/// scroll begun without the key stays a scroll, whatever is pressed as it moves. Pure.
nonisolated struct TrackpadScroll {
  /// What a scroll is.
  enum Kind: Equatable {
    /// The Mac's scroll.
    case scroll
    /// A system swipe.
    case swipe
    /// Nothing: it began off the picture.
    case nothing
  }

  /// What the scroll under way, or the last one, is.
  private(set) var kind = Kind.scroll
  // How far the swipe has moved since it began, in the scroll's points.
  private var travel = CGPoint.zero

  /// A scroll began.
  ///
  /// - Parameters:
  ///   - onPicture: Whether it began over the picture.
  ///   - keyboard: The modifiers held on the keyboard as it began.
  ///   - down: The other modifiers down: latched on the keys row, or held on the Mac by the keys sent.
  ///   - key: The key chosen for the swipes.
  /// - Returns: What it is.
  mutating func began(onPicture: Bool, keyboard: Modifiers, down: Modifiers, key: SwipeKey) -> Kind {
    travel = .zero
    guard onPicture else {
      kind = .nothing
      return kind
    }
    let all = keyboard.union(down)
    let alone = key.modifier.map { keyboard.contains($0) && all.intersection(.chord) == $0 }
    kind = alone == true ? .swipe : .scroll
    return kind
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
