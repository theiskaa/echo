import SwiftUI

/// The middle of the keys row where its keys don't all show: a card of the side cards' glass, as wide as its longer
/// page shows, holding its two pages of keys that scroll (``KeyRowMiddlePage``): the person's keys, and the shortcut
/// keys, which show in their place while More has them swapped in. A swap cross-fades the pages in place on the card
/// (``KeysSwapPage``), which never moves, and each page keeps where it was scrolled to.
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
      KeyRowMiddlePage(keys: layout.page(swapped: true), layout: layout, state: state, rests: false, send: send)
        .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
    }
    .frame(width: (CGFloat(layout.whole) + layout.cut) * layout.cell)
    .clipped()
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: .middle))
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
