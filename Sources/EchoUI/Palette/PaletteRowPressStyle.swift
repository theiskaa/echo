import SwiftUI

/// A command palette row as a finger presses it, as a system list's row: on the pressed fill the moment the finger
/// comes down, behind its tint where it is lit, and let go as the finger lifts or the list scrolls away from under it,
/// the row itself never dimming. A Mac keeps the plain button's look.
struct PaletteRowPressStyle: ButtonStyle {
  /// The fill's corners, the lit tint's.
  let radius: CGFloat

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .background {
        if configuration.isPressed {
          RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(Colors.fillPressed)
            .transition(.opacity)
        }
      }
      // Lit at once, let go softly.
      .animation(configuration.isPressed ? nil : Motion.strong(Motion.lightOut), value: configuration.isPressed)
  }
}
