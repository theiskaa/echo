import CoreGraphics
import EchoWire

/// A scroll on this device as the wire's ``Scroll``: points from a trackpad with its gesture's phases and from a mouse
/// wheel, the coasting after a lift, and a finger's travel on the picture. A trackpad's points go as UIKit gives them,
/// unscaled, as the Mac viewer sends its own, in the direction this device's Natural Scrolling setting gives them, as
/// a Mac's own deltas follow the Mac's. A finger's go as far on the Mac as the finger went over the picture, so what
/// is under it stays under it.
nonisolated enum ScrollMapping {
  /// A two-finger scroll on a trackpad.
  ///
  /// - Parameters:
  ///   - translation: Its movement since the last, in points.
  ///   - phase: Where the gesture is.
  /// - Returns: The scroll.
  static func trackpad(_ translation: CGPoint, phase: ScrollPhase) -> Scroll {
    scroll(translation, phase: phase, momentum: .none)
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
    onMac(translation, picture: picture, display: display)
      .map { scroll($0, phase: phase, momentum: .none) }
  }

  /// A travel or a speed over the picture as the Mac's points: scaled by how many of the Mac's points each point of the
  /// picture shows.
  ///
  /// - Parameters:
  ///   - point: The travel or speed, in the stage's points.
  ///   - picture: The picture's size on the stage, in points.
  ///   - display: The shown display's size in the Mac's points.
  /// - Returns: It in the Mac's points; none while the picture has no size.
  static func onMac(_ point: CGPoint, picture: CGSize, display: CGSize) -> CGPoint? {
    guard picture.width > 0, picture.height > 0 else {
      return nil
    }
    return CGPoint(x: point.x * display.width / picture.width, y: point.y * display.height / picture.height)
  }

  /// A mouse wheel's step, which has no gesture: in points, as UIKit gives no notches to count lines by.
  ///
  /// - Parameter translation: Its movement, in points.
  /// - Returns: The scroll.
  static func wheel(_ translation: CGPoint) -> Scroll {
    scroll(translation, phase: .none, momentum: .none)
  }

  /// A step of the coasting after the fingers lifted, which has no gesture of its own.
  ///
  /// - Parameters:
  ///   - distance: How far it moved since the last step, in points.
  ///   - momentum: Where the coasting is.
  /// - Returns: The scroll.
  static func coast(_ distance: CGPoint, momentum: ScrollMomentum) -> Scroll {
    scroll(distance, phase: .none, momentum: momentum)
  }

  private static func scroll(_ delta: CGPoint, phase: ScrollPhase, momentum: ScrollMomentum) -> Scroll {
    Scroll(dx: Scroll.units(delta.x), dy: Scroll.units(delta.y), lines: false, phase: phase, momentum: momentum)
  }
}
