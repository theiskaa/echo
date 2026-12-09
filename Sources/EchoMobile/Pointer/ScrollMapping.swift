import CoreGraphics
import EchoWire

/// A scroll on the iPad as the wire's ``Scroll``: points from a trackpad with its gesture's phases, lines from a mouse
/// wheel, and the coasting after a lift. Points go as UIKit gives them, unscaled, as the Mac viewer sends its own, in
/// the direction the iPad's Natural Scrolling setting gives them, as a Mac's own deltas follow the Mac's.
nonisolated enum ScrollMapping {
  /// A two-finger scroll on a trackpad.
  ///
  /// - Parameters:
  ///   - translation: Its movement since the last, in points.
  ///   - phase: Where the gesture is.
  /// - Returns: The scroll.
  static func trackpad(_ translation: CGPoint, phase: ScrollPhase) -> Scroll {
    scroll(translation, lines: false, phase: phase, momentum: .none)
  }

  /// A mouse wheel's step, which has no gesture: in lines, as a Mac's wheel scrolls, once the points UIKit gives a
  /// notch are known; in points until then.
  ///
  /// - Parameters:
  ///   - translation: Its movement, in points.
  ///   - pointsPerNotch: The points UIKit gives one notch of the wheel, if known.
  /// - Returns: The scroll.
  static func wheel(_ translation: CGPoint, pointsPerNotch: CGFloat?) -> Scroll {
    guard let pointsPerNotch, pointsPerNotch > 0 else {
      return scroll(translation, lines: false, phase: .none, momentum: .none)
    }
    let lines = CGPoint(x: translation.x / pointsPerNotch, y: translation.y / pointsPerNotch)
    return scroll(lines, lines: true, phase: .none, momentum: .none)
  }

  /// A step of the coasting after the fingers lifted, which has no gesture of its own.
  ///
  /// - Parameters:
  ///   - distance: How far it moved since the last step, in points.
  ///   - momentum: Where the coasting is.
  /// - Returns: The scroll.
  static func coast(_ distance: CGPoint, momentum: ScrollMomentum) -> Scroll {
    scroll(distance, lines: false, phase: .none, momentum: momentum)
  }

  private static func scroll(_ delta: CGPoint, lines: Bool, phase: ScrollPhase, momentum: ScrollMomentum) -> Scroll {
    Scroll(dx: hundredths(delta.x), dy: hundredths(delta.y), lines: lines, phase: phase, momentum: momentum)
  }

  private static func hundredths(_ value: CGFloat) -> Int32 {
    let units = value * Scroll.unit
    return Int32(clamping: Int(units.rounded()))
  }
}
