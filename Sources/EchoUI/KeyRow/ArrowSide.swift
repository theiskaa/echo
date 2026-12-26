import SwiftUI

/// The side of the arrows' dial that lights for the arrow going (``ArrowJoystick``): the quarter toward it, from under
/// the knob out to near the rim, its corners round.
struct ArrowSide: Shape {
  /// The way its arrow points from the middle.
  let toward: Angle

  func path(in rect: CGRect) -> Path {
    let side = min(rect.width, rect.height)
    let round = JoystickLook.sideCorner * side
    let middle = CGPoint(x: rect.midX, y: rect.midY)
    let (inner, outer) = (JoystickLook.sideFrom * side + round, JoystickLook.sideTo * side - round)
    // Each end stands the corner's width in from the quarter's side, as the line that rounds it takes that back.
    let near = JoystickLook.quarter - .radians(asin(round / inner))
    let far = JoystickLook.quarter - .radians(asin(round / outer))
    var path = Path()
    path.addArc(center: middle, radius: outer, startAngle: toward - far, endAngle: toward + far, clockwise: false)
    path.addArc(center: middle, radius: inner, startAngle: toward + near, endAngle: toward - near, clockwise: true)
    path.closeSubpath()
    return path.union(path.strokedPath(StrokeStyle(lineWidth: round * 2, lineJoin: .round)))
  }
}
