import SwiftUI

/// A key of the keys row on its face: a bare cell at rest, as the keys of the system's own keyboard bar are, with a
/// fill only while it says something. Pressed, held by a finger, or on, as More while the shortcut keys show, the
/// pressed fill; held once, the accent's tint with its face in the accent; locked, the solid accent with its face in
/// white, the key drawing the short bar under it (``KeyRowKeyFace``), and a little darker under a finger. On the row
/// the fill is a true circle centred in the cell, clear of its neighbours'; on the panel of the Mac's commands, a tile
/// standing in from its cell. The cell the finger touches is the whole of it.
struct KeyRowFill: ViewModifier {
  /// The key's latch; nil for a key that doesn't latch.
  let latch: Latch?
  /// Whether a finger presses it, or it is on.
  let pressed: Bool
  /// The circle's width on the row; nil for a tile, as on the panel of the Mac's commands.
  let circle: CGFloat?

  func body(content: Content) -> some View {
    content
      .foregroundStyle(ink)
      .background { shape }
      // The whole cell takes the finger, its corners too; the fill alone is round.
      .contentShape(Rectangle())
  }

  private var shape: some View {
    Group {
      if let circle {
        Circle()
          .fill(fill)
          .frame(width: circle, height: circle)
      } else {
        RoundedRectangle(cornerRadius: KeyRowLayout.tileCorner, style: .continuous)
          .fill(fill)
          .padding(KeyRowLayout.fillInset)
      }
    }
    // Its fill only, as a native prominent button's; its face stays white.
    .brightness(latch == .locked && pressed ? ControlLayout.pressedDarken : 0)
  }

  private var ink: AnyShapeStyle {
    switch latch {
    case .locked: AnyShapeStyle(Colors.onAccent)
    case .once: AnyShapeStyle(Color.accentColor)
    default: AnyShapeStyle(Color.primary)
    }
  }

  private var fill: AnyShapeStyle {
    switch (latch, pressed) {
    case (.locked, _): AnyShapeStyle(Color.accentColor)
    case (.held, _), (_, true): AnyShapeStyle(Colors.keyPressed)
    case (.once, _): AnyShapeStyle(Colors.accentHeld)
    default: AnyShapeStyle(Color.clear)
    }
  }
}
