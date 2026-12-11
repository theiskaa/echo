import SwiftUI

/// Where one arrowhead of the arrows' joystick stands in its symbol's frame (``ArrowJoystick``): the quarter of the
/// ring's inside toward its arrow, past the dot and short of the ring, which holds that arrowhead alone.
struct ArrowJoystickHead: Shape {
  /// The way its arrow points from the middle.
  let toward: Angle

  func path(in rect: CGRect) -> Path {
    let middle = CGPoint(x: rect.midX, y: rect.midY)
    let side = min(rect.width, rect.height)
    let spread = KeyRowLayout.joystickHeadSpread
    var path = Path()
    path.addArc(
      center: middle,
      radius: side * KeyRowLayout.joystickHeads.upperBound,
      startAngle: toward - spread,
      endAngle: toward + spread,
      clockwise: false
    )
    path.addArc(
      center: middle,
      radius: side * KeyRowLayout.joystickHeads.lowerBound,
      startAngle: toward + spread,
      endAngle: toward - spread,
      clockwise: true
    )
    path.closeSubpath()
    return path
  }
}
