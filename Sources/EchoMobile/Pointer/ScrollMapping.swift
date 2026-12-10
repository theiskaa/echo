import CoreGraphics
import EchoWire

/// A scroll on the iPad as the wire's ``Scroll``: points from a trackpad with its gesture's phases, lines from a mouse
/// wheel, the coasting after a lift, and a finger's travel on the picture. A trackpad's points go as UIKit gives them,
/// unscaled, as the Mac viewer sends its own, in the direction the iPad's Natural Scrolling setting gives them, as a
/// Mac's own deltas follow the Mac's. A finger's go as far on the Mac as the finger went over the picture, so what is
/// under it stays under it.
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

  /// A finger's travel over the picture, as the Mac's points: scaled by how many of the Mac's points each point of the
  /// picture shows, so the page moves with the finger at Fit and at 100% alike.
  ///
  /// - Parameters:
  ///   - translation: Its movement since the last, in the stage's points.
  ///   - picture: The picture's size on the stage, in points.
  ///   - display: The shown display's size in the Mac's points.
  ///   - phase: Where the gesture is.
  /// - Returns: The scroll; none while the picture has no size.
  static func touch(_ translation: CGPoint, picture: CGSize, display: CGSize, phase: ScrollPhase) -> Scroll? {
    guard picture.width > 0, picture.height > 0 else {
      return nil
    }
    let scaled = CGPoint(
      x: translation.x * display.width / picture.width,
      y: translation.y * display.height / picture.height
    )
    return scroll(scaled, lines: false, phase: phase, momentum: .none)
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
