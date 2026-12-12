import SwiftUI

/// The arc on the edge of the arrows' joystick beside the arrow going (``ArrowJoystick``): the middle line of its
/// stroke, round the well's middle between that arrowhead's tip and the edge, as its look draws it (``JoystickLook``).
struct ArrowJoystickArc: Shape {
  /// The way its arrow points from the middle.
  let toward: Angle
  /// The joystick's look.
  let look: JoystickLook

  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.addArc(
      center: CGPoint(x: rect.midX, y: rect.midY),
      radius: min(rect.width, rect.height) * look.arc,
      startAngle: toward - JoystickLook.arcSpread,
      endAngle: toward + JoystickLook.arcSpread,
      clockwise: false
    )
    return path
  }
}
