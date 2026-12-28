import CoreGraphics
import EchoUI

/// The arrow a slide on the keys row's joystick presses, the four arrows as one key. Its quarters would be under the
/// touch minimum, so it is pressed by sliding, not by tapping a quarter: a touch that slides ``reach`` from the stick's
/// middle presses the arrow the slide points at, once it points clearly: a slide near a diagonal waits until one way
/// leads by ``lead``, or until the knob is at its rim. A flick presses it once; a slide that stays holds it,
/// repeating as a held key does, until the finger lifts or comes back within ``release`` of the middle; it turns to
/// another arrow only once the other way leads by ``turn``, so a finger resting at the reach or on a diagonal never
/// flickers between two. A touch that doesn't slide presses nothing. The middle is where the finger landed, and trails
/// a finger that goes past the rim (``JoystickPull``), so one far out lets go, or turns, as near as one that is not.
/// Pure.
nonisolated struct ArrowSlide {
  /// How far a touch slides before it presses an arrow: 12 pt, half the way to the knob's edge
  /// (``KeyRowLayout/stickReach``), so a thumb that rolls as it lands presses none and the knob shows the way before
  /// the arrow goes. At 6 pt arrows went before the person had chosen one. Unmeasured.
  private static let reach: CGFloat = 12
  /// How many times farther one way than the other a slide goes before it presses an arrow short of the rim: within
  /// about 35° of an arrow's way. Unmeasured.
  private static let lead: CGFloat = 1.4
  /// How near the stick's middle a finger comes back before the arrow held is let go: half the reach, so a finger
  /// resting at the reach holds it.
  private static let release = reach / 2
  /// How far the other way must lead before a held arrow turns to another, so a slide on a diagonal holds one.
  private static let turn: CGFloat = 6

  /// The arrow the touch holds down, while it does.
  private(set) var arrow: KeyRowKey?

  /// The finger is `translation` from the stick's middle.
  ///
  /// - Parameter translation: How far, across and down.
  /// - Returns: The arrow that comes up and the one that goes down, where the one held changes.
  mutating func slide(_ translation: CGSize) -> (up: KeyRowKey?, down: KeyRowKey?) {
    let next = Self.arrow(translation, holding: arrow)
    guard next != arrow else {
      return (nil, nil)
    }
    defer { arrow = next }
    return (arrow, next)
  }

  /// The finger lifted, or its touch ended.
  ///
  /// - Returns: The arrow that comes up, if one was held.
  mutating func lift() -> KeyRowKey? {
    defer { arrow = nil }
    return arrow
  }

  // The arrow a slide this far points at, holding `held` until the finger is back near the middle or clearly the
  // other way.
  private static func arrow(_ translation: CGSize, holding held: KeyRowKey?) -> KeyRowKey? {
    let distance = hypot(translation.width, translation.height)
    let across = abs(translation.width)
    let upright = abs(translation.height)
    guard let held else {
      let clear = max(across, upright) >= min(across, upright) * lead
      let decided = distance >= reach && clear || distance >= KeyRowLayout.stickReach
      return decided ? main(translation, across: across > upright) : nil
    }
    guard distance >= release else {
      return nil
    }
    let heldAcross = held == .left || held == .right
    let leads = heldAcross ? upright - across : across - upright
    return main(translation, across: leads > turn ? !heldAcross : heldAcross)
  }

  // The arrow along one axis, by the slide's side of the middle.
  private static func main(_ translation: CGSize, across: Bool) -> KeyRowKey {
    if across {
      return translation.width < 0 ? .left : .right
    }
    return translation.height < 0 ? .up : .down
  }
}
