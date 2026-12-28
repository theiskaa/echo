import SwiftUI

/// One arrowhead of the arrows' joystick, on its key and its dial: a triangle pointing out toward its arrow, solid once
/// drawn with its look's line (``JoystickLook/line(side:)``).
struct ArrowJoystickHead: Shape {
  /// The way its arrow points from the middle.
  let toward: Angle
  /// The joystick's look.
  let look: JoystickLook

  func path(in rect: CGRect) -> Path {
    look.head(toward: toward, in: rect)
  }
}
