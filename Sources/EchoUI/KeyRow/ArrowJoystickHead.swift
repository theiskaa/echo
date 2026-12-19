import SwiftUI

/// One arrowhead of the arrows' joystick in its well's frame (``ArrowJoystick``): a solid triangle pointing out toward
/// its arrow, as its look draws it (``JoystickLook``).
struct ArrowJoystickHead: Shape {
  /// The way its arrow points from the middle.
  let toward: Angle
  /// The joystick's look.
  let look: JoystickLook

  func path(in rect: CGRect) -> Path {
    look.head(toward: toward, in: rect)
  }
}
