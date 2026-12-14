import SwiftUI

/// The middle of the keys row where its keys don't all show: a card of the side cards' glass, as wide as its longer
/// page shows, holding its two pages of keys that scroll (``KeyRowMiddlePage``): the person's keys, and the shortcut
/// keys, which show in their place while More has them swapped in, All Keys pinned at their end so it is always in
/// view and only the keys before it scroll. A swap cross-fades the pages in place on the card (``KeysSwapPage``),
/// which never moves, and each page keeps where it was scrolled to.
struct KeyRowMiddle: View {
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// The glass's corner.
  let corner: CGFloat
  let send: (KeyRowEvent) -> Void

  var body: some View {
    ZStack {
      KeyRowMiddlePage(keys: layout.page(swapped: false), layout: layout, state: state, rests: true, send: send)
        .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
      shortcuts
        .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
    }
    .frame(width: (CGFloat(layout.whole) + layout.cut) * layout.cell)
    .clipped()
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: .middle))
  }

  // The shortcut keys' page: the keys that scroll in the room the pinned ones leave, then the pinned ones, all on the
  // page's one pitch.
  private var shortcuts: some View {
    let room = layout.shortcutsRoom
    return HStack(spacing: .zero) {
      KeyRowMiddlePage(keys: layout.scrollingShortcuts, layout: room, state: state, rests: false, send: send)
        .frame(width: (CGFloat(room.whole) + room.cut) * room.cell)
      ForEach(state.caps(layout.pinnedShortcuts), id: \.key) { cap in
        KeyRowKeyFace(cap: cap, width: room.cell, height: layout.key, send: send)
          .modifier(AllKeysAnchor(key: cap.key, list: state.allKeys, send: send))
      }
    }
  }
}

#if DEBUG
  #Preview("A phone's middle, with ⌃ pinned at its edge, and the shortcut keys swapped in") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.keyRowPinned, PreviewStates.keyRowSwapped], id: \.swapped) { row in
        let layout = KeyRowFit.layout(
          width: PreviewStates.phoneWidth,
          key: KeyRowLayout.key,
          left: row.left,
          middle: row.middle,
          right: row.right,
          shortcuts: row.shortcuts
        )
        KeyRowMiddle(layout: layout, state: row, corner: KeyRowFit.height(key: KeyRowLayout.key) / 2) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
