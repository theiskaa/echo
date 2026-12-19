import CoreGraphics
import EchoUI

/// The arrow a slide on the keys row's joystick presses, the four arrows as one key. Its quarters would be under the
/// touch minimum, so it is pressed by sliding, not by tapping a quarter: a touch that slides ``reach`` from where it
/// landed presses the arrow in the slide's main direction. A flick presses it once; a slide that stays holds it,
/// repeating as a held key does, until the finger lifts or comes back within ``release`` of where it landed; it turns
/// to another arrow only once the other way leads by ``turn``, so a finger resting at the reach or on a diagonal never
/// flickers between two. A touch that doesn't slide presses nothing. Pure.
nonisolated struct ArrowSlide {
  /// How far a touch slides before it presses an arrow: 6 pt, past a finger's wobble as it lands and a third of the
  /// way to the knob's edge (``KeyRowLayout/knobReach``), so the arrow goes as soon as the knob shows it leaning.
  /// Unmeasured.
  private static let reach: CGFloat = 6
  /// How near where it landed a finger comes back before the arrow held is let go: half the reach, so a finger
  /// resting at the reach holds it.
  private static let release = reach / 2
  /// How far the other way must lead before a held arrow turns to another, so a slide on a diagonal holds one.
  private static let turn: CGFloat = 4

  /// The arrow the touch holds down, while it does.
  private(set) var arrow: KeyRowKey?

  /// The finger is `translation` from where it landed.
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

  /// Whether a finger `translation` from where it landed has taken the knob to its rim, where it stops.
  ///
  /// - Parameter translation: How far the finger is from where it landed.
  /// - Returns: Whether it has.
  static func atRim(_ translation: CGSize) -> Bool {
    hypot(translation.width, translation.height) >= KeyRowLayout.knobReach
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
      return distance >= reach ? main(translation, across: across > upright) : nil
    }
    guard distance >= release else {
      return nil
    }
    let heldAcross = held == .left || held == .right
    let leads = heldAcross ? upright - across : across - upright
    return main(translation, across: leads > turn ? !heldAcross : heldAcross)
  }

  // The arrow along one axis, by the slide's side of where it landed.
  private static func main(_ translation: CGSize, across: Bool) -> KeyRowKey {
    if across {
      return translation.width < 0 ? .left : .right
    }
    return translation.height < 0 ? .up : .down
  }
}
