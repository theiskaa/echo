import SwiftUI

/// The middle of the keys row where its keys don't all show: a card of the side cards' glass, as wide as its longer
/// page shows and the keys fixed at its end, holding its two pages of keys, which scroll where they don't all show
/// (``KeyRowMiddlePage``): the person's keys, and the shortcut keys, which show in their place while More has them
/// swapped in, All Keys pinned at their end so it is always in view and only the keys before it scroll; then More,
/// which stays where it stands as the keys scroll under the fade before it. A swap cross-fades the pages in place on
/// the card (``KeysSwapPage``), which never moves, and each page keeps where it was scrolled to.
struct KeyRowMiddle<Fixed: View>: View {
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// The glass's corner.
  let corner: CGFloat
  /// Whether its pages are dimmed, as while a finger holds the arrows.
  var dimmed = false
  let send: (KeyRowEvent) -> Void
  /// The keys fixed at its end, drawn as the row draws them.
  @ViewBuilder let fixed: Fixed

  var body: some View {
    HStack(spacing: .zero) {
      ZStack {
        own
          .modifier(KeysSwapPage(shows: !state.swapped, waitsAbove: true))
        shortcuts
          .modifier(KeysSwapPage(shows: state.swapped, waitsAbove: false))
      }
      .frame(width: CGFloat(layout.whole) * layout.cell)
      .clipped()
      .opacity(dimmed ? KeyRowLayout.dimmedWhileHeld : 1)
      fixed
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: corner)
    .modifier(KeyRowGlassMark(id: .middle))
  }

  // The person's page: still where every key of it shows, its keys pressed at once, and else scrolling.
  @ViewBuilder private var own: some View {
    let keys = layout.page(swapped: false)
    if layout.showsPersonsKeys {
      HStack(spacing: .zero) {
        ForEach(state.caps(keys), id: \.key) { cap in
          KeyRowKeyFace(cap: cap, width: layout.cell, height: layout.key, send: send)
            .modifier(AllKeysAnchor(key: cap.key, list: state.allKeys, send: send))
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    } else {
      KeyRowMiddlePage(keys: keys, layout: layout, state: state, rests: true, send: send)
    }
  }

  // The shortcut keys' page: the keys that scroll in the room the pinned ones leave, then the pinned ones, all on the
  // page's one pitch.
  private var shortcuts: some View {
    let room = layout.shortcutsRoom
    return HStack(spacing: .zero) {
      KeyRowMiddlePage(keys: layout.scrollingShortcuts, layout: room, state: state, rests: false, send: send)
        .frame(width: CGFloat(room.whole) * room.cell)
      ForEach(state.caps(layout.pinnedShortcuts), id: \.key) { cap in
        KeyRowKeyFace(cap: cap, width: room.cell, height: layout.key, send: send)
          .modifier(AllKeysAnchor(key: cap.key, list: state.allKeys, send: send))
      }
    }
  }
}

#if DEBUG
  #Preview("A phone's middle, with ⌃ pinned at its edge, and the shortcut keys swapped in, More at its end") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.keyRowPinned, PreviewStates.keyRowSwapped], id: \.swapped) { row in
        let layout = PreviewStates.phoneLayout(row)
        KeyRowMiddle(layout: layout, state: row, corner: KeyRowFit.height(key: KeyRowLayout.key) / 2) { _ in
        } fixed: {
          ForEach(row.caps(layout.fixed), id: \.key) { cap in
            KeyRowKeyFace(cap: cap, width: layout.cell, height: layout.key) { _ in }
          }
        }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
