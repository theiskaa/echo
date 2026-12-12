import SwiftUI

extension Palette {
  /// The arrows' joystick's well at its lightest, a little above its middle, and at its edge: a shade of the row's
  /// glass, so the well reads as pressed into it in light and dark.
  static let joystickWellLight = adaptive(
    light: .black.withAlphaComponent(0.04),
    dark: .white.withAlphaComponent(0.16)
  )
  static let joystickWellEdge = adaptive(
    light: .black.withAlphaComponent(0.09),
    dark: .white.withAlphaComponent(0.05)
  )
  /// The well's hairline edge.
  static let joystickRim = adaptive(light: .black.withAlphaComponent(0.1), dark: .white.withAlphaComponent(0.16))
  /// The dot at its middle: white in light and dark, as a thumbstick's top.
  static let joystickDot = Color.white
}
