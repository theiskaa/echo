import SwiftUI

/// A row that is a button, as in a menu: lit while the pointer or keyboard is on it, darker while pressed. On iOS the
/// system lights it under a pointer.
struct RowButtonStyle: ButtonStyle {
  let isLit: Bool
  var radius = Radius.row

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .background(
        configuration.isPressed ? Colors.fillPressed : isLit ? Colors.fill : .clear,
        in: RoundedRectangle(cornerRadius: radius)
      )
      .contentShape(RoundedRectangle(cornerRadius: radius))
      .modifier(PointerLight(outline: RoundedRectangle(cornerRadius: radius)))
      // Lights at once, as a menu does, and lets go softly.
      .animation(Motion.strong(isLit ? Motion.lightIn : Motion.lightOut), value: isLit)
      .animation(nil, value: configuration.isPressed)
  }
}
