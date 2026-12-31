import SwiftUI

/// A card on the keys, the panel of the Mac's commands or the card of its windows, in the room that is their drawer
/// (``DrawerRoom``): on the command palette's solid face with a shade round it, as the Mac's picture behind glass would
/// show through between a card's windows, and out behind the keys while the drawer is in (``KeysDrawer``). As it
/// slides, what is on it tells the place it goes to, so a finger held on ⌘ that slides to a command at once finds the
/// one that will be there.
struct DrawerCard: ViewModifier {
  /// Where the keys are from the card.
  let keys: Edge
  /// Between the card and the keys.
  let gap: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.drawerStands) private var stands

  func body(content: Content) -> some View {
    // As far as its shade shows.
    let past = gap + 2 * WindowCardLayout.shade
    let slide = DrawerSlide(share: stands || reduceMotion ? 0 : 1, keys: keys, past: past)
    content
      .background { face }
      .modifier(slide.ignoredByLayout())
  }

  private var face: some View {
    let shape = RoundedRectangle(cornerRadius: KeyRowLayout.panelCorner, style: .continuous)
    return Colors.paletteCard
      .clipShape(shape)
      .shadow(color: Colors.padCardShade, radius: WindowCardLayout.shade, y: WindowCardLayout.shadeDrop)
      .overlay {
        shape.strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
      }
  }
}
