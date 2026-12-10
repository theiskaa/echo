import CoreGraphics
import EchoUI

/// The four arrows as one key of the keys row, where four keys don't fit. Its quarters would be under the touch
/// minimum, so it is pressed by sliding, not by tapping a quarter: a touch that slides ``reach`` from where it landed
/// presses the arrow in the slide's main direction. A flick presses it once; a slide that stays holds it, repeating
/// as a held key does, until the finger lifts or slides back to the middle; a slide toward another arrow presses that
/// one instead. A touch that doesn't slide presses nothing. Pure.
nonisolated struct ArrowPad: Equatable {
  /// How far a touch slides before it presses an arrow: 8 pt, past a finger's wobble as it lands; the device run
  /// judges it.
  static let reach: CGFloat = 8

  /// The arrow the touch holds down, while it does.
  private(set) var arrow: KeyRowKey?

  /// The finger is `translation` from where it landed.
  ///
  /// - Parameter translation: How far, across and down.
  /// - Returns: The arrow that comes up and the one that goes down, where the one held changes.
  mutating func slide(_ translation: CGSize) -> (up: KeyRowKey?, down: KeyRowKey?) {
    let next = Self.arrow(translation)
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

  // The arrow a slide this far points at: none within reach of where it landed.
  private static func arrow(_ translation: CGSize) -> KeyRowKey? {
    guard hypot(translation.width, translation.height) >= reach else {
      return nil
    }
    if abs(translation.width) > abs(translation.height) {
      return translation.width < 0 ? .left : .right
    }
    return translation.height < 0 ? .up : .down
  }
}
