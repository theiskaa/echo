import SwiftUI

/// The middle of the keys row where its keys don't all show: a card of the side cards' glass, as wide as its longer
/// page shows, holding one page of keys that scrolls (``KeyRowMiddlePage``): the person's keys, or, while More has
/// them swapped in, the shortcut keys. A swap cross-fades the pages in place on the card, which never moves.
struct KeyRowMiddle: View {
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// The glass's corner.
  let corner: CGFloat
  let send: (KeyRowEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      KeyRowMiddlePage(
        keys: layout.page(swapped: state.swapped),
        layout: layout,
        state: state,
        rests: !state.swapped,
        send: send
      )
      .id(state.swapped)
      .transition(Motion.keysSwapPage(still: reduceMotion))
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
