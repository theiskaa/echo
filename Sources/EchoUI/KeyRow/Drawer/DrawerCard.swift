import SwiftUI

/// The drawer of the keys under what is on it, the panel of the Mac's commands or the card of its windows, in its room
/// (``DrawerRoom``): the command palette's solid face with a shade round it, as the Mac's picture behind glass would
/// show through between a card's windows, out behind the keys while the drawer is in (``KeysDrawer``). As one of the
/// two gives way to the other it goes from the one's size to the other's, and what is on it shows only within it; the
/// two themselves stand still, each in its place, the old gone before the new comes (``Motion/wordsSwap(still:)``).
struct DrawerCard: ViewModifier {
  /// Where the keys are from the card.
  let keys: Edge
  /// Between the card and the keys.
  let gap: CGFloat
  /// Whether the Mac's windows are on it, rather than its commands.
  let showsWindows: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  // What is on it slides apart from it (``DrawerSliding``): within one slide, a change of height would move the old.
  func body(content: Content) -> some View {
    content
      .mask { moves(shape) }
      .background { moves(face) }
  }

  private func moves(_ part: some View) -> some View {
    part
      .modifier(DrawerSliding(keys: keys, gap: gap))
      .animation(reduceMotion ? nil : Motion.windowCard, value: showsWindows)
  }

  private var face: some View {
    Colors.paletteCard
      .clipShape(shape)
      .shadow(color: Colors.padCardShade, radius: WindowCardLayout.shade, y: WindowCardLayout.shadeDrop)
      .overlay {
        shape.strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
      }
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.panelCorner, style: .continuous)
  }
}
