import SwiftUI

/// A key of the keys row on its face: a bare cell at rest, as the keys of the system's own keyboard bar are, with a
/// fill only while it says something. Pressed, held by a finger, or on, as More while its tray is open, the pressed
/// fill; held once, the accent's tint with a ring in the accent round it; locked, the solid accent with its glyph in
/// white and a short bar under it, as a Caps Lock key's light. Each fill stands in from the cell all round, so the
/// row's glass shows round it; the cell the finger touches is the whole of it.
struct RowKeyFace: ViewModifier {
  /// The key's latch; nil for a key that doesn't latch.
  let latch: Latch?
  /// Whether a finger presses it, or it is on.
  let pressed: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(latch == .locked ? Palette.onAccent : Color.primary)
      .background(fill, in: shape.inset(by: KeyRowLayout.fillInset))
      .overlay {
        shape
          .inset(by: KeyRowLayout.fillInset)
          .strokeBorder(Color.accentColor, lineWidth: KeyRowLayout.onceRing)
          .opacity(latch == .once ? 1 : 0)
      }
      .overlay(alignment: .bottom) {
        Capsule()
          .fill(Palette.onAccent)
          .frame(width: KeyRowLayout.lockBar.width, height: KeyRowLayout.lockBar.height)
          .padding(.bottom, KeyRowLayout.lockBarLift)
          .opacity(latch == .locked ? 1 : 0)
      }
      .contentShape(shape)
  }

  private var fill: AnyShapeStyle {
    switch (latch, pressed) {
    case (.locked, _): AnyShapeStyle(Color.accentColor)
    case (.held, _), (_, true): AnyShapeStyle(Palette.keyPressed)
    case (.once, _): AnyShapeStyle(Palette.accentHeld)
    default: AnyShapeStyle(Color.clear)
    }
  }

  private var shape: Capsule {
    Capsule(style: .continuous)
  }
}
