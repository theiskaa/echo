import SwiftUI

/// A circle in the typing row's field, for a symbol alone: Insert filled with the accent, as Messages' send is, and
/// Insert and Return in the neutral fill beside it. While nothing can go, both are the neutral fill with faint glyphs.
/// It takes a touch past its edge (``ControlTouch/circle``).
struct TypingCircleStyle: ButtonStyle {
  /// Whether it is the row's one main action, in the accent.
  let prominent: Bool
  /// Its side.
  let side: CGFloat

  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(Typography.headline)
      .foregroundStyle(ink)
      .frame(width: side, height: side)
      .background {
        Circle()
          .fill(fill(pressed: configuration.isPressed))
          // A pressed Insert darkens its fill only, as a native prominent button does; its glyph stays white.
          .brightness(configuration.isPressed && filled ? ControlLayout.pressedDarken : 0)
      }
      .animation(Motion.strong(Motion.crossFade), value: isEnabled)
      // Its colours alone cross-fade: where the field put it moves with the field.
      .geometryGroup()
      .contentShape(ControlTouch.circle)
      .modifier(PointerLight(outline: .circle))
  }

  // Whether it shows the accent now.
  private var filled: Bool {
    prominent && isEnabled
  }

  private func fill(pressed: Bool) -> Color {
    if filled {
      return Color.accentColor
    }
    return pressed && isEnabled ? Colors.fillPressed : Colors.fill
  }

  private var ink: Color {
    if filled {
      return Colors.onAccent
    }
    return isEnabled ? Color.primary : Colors.secondaryLabel
  }
}
