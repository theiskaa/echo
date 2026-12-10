import SwiftUI

/// A key of the keys row on its face: the key cap's fill at the row's size, and, for a modifier, its latch. Held once,
/// the accent's tint with a ring in the accent round it; locked, the solid accent with its glyph in white; held by a
/// finger, or pressed, the pressed fill.
struct RowKeyFace: ViewModifier {
  /// The key's latch; nil for a key that doesn't latch.
  let latch: Latch?
  /// Whether a finger presses it.
  let pressed: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(latch == .locked ? Palette.onAccent : Color.primary)
      .background(fill, in: shape)
      .overlay {
        shape
          .strokeBorder(Color.accentColor, lineWidth: KeyRowLayout.onceRing)
          .opacity(latch == .once ? 1 : 0)
      }
      .contentShape(shape)
  }

  private var fill: AnyShapeStyle {
    switch (latch, pressed) {
    case (.locked, _): AnyShapeStyle(Color.accentColor)
    case (.held, _), (_, true): AnyShapeStyle(.tertiary)
    case (.once, _): AnyShapeStyle(Palette.accentHeld)
    default: AnyShapeStyle(Palette.keyCapFill)
    }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.keyCorner, style: .continuous)
  }
}
