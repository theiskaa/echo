import SwiftUI

/// A window on the card of the Mac's windows as a button: a fill round it, and a little smaller, while a finger presses
/// it; tinted where it is the one in front and has no picture to ring.
struct WindowTileStyle: ButtonStyle {
  /// Whether it is the one in front, shown by a tint.
  let tinted: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    let pressed = configuration.isPressed
    configuration.label
      .background {
        RoundedRectangle(cornerRadius: WindowCardLayout.fillCorner, style: .continuous)
          .fill(pressed ? Colors.fillPressed : tinted ? Colors.paletteTint : .clear)
          .padding(.horizontal, -WindowCardLayout.reach)
          .padding(.vertical, tinted ? .zero : -WindowCardLayout.reach / 2)
      }
      .scaleEffect(pressed && !reduceMotion ? WindowCardLayout.pressedScale : 1)
      .animation(Motion.press, value: pressed)
  }
}
