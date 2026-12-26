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
    if layout.showsPersonsKeys {
      still(layout.page(swapped: false), cell: layout.pageCell(swapped: false))
        .frame(maxWidth: .infinity, alignment: .leading)
    } else {
      KeyRowMiddlePage(keys: layout.page(swapped: false), layout: layout, state: state, rests: true, send: send)
    }
  }

  // The shortcut keys' page: still where every key of it shows, and else the keys that scroll in the room the pinned
  // ones leave, then the pinned ones, all on the page's one pitch.
  @ViewBuilder private var shortcuts: some View {
    if layout.showsShortcuts {
      still(layout.page(swapped: true), cell: layout.pageCell(swapped: true))
        .frame(maxWidth: .infinity, alignment: .leading)
    } else {
      let room = layout.shortcutsRoom
      HStack(spacing: .zero) {
        KeyRowMiddlePage(keys: layout.scrollingShortcuts, layout: room, state: state, rests: false, send: send)
          .frame(width: CGFloat(room.whole) * room.cell)
        still(layout.pinnedShortcuts, cell: room.cell)
      }
    }
  }

  // Keys that stand still side by side, the modifiers parted from the others.
  private func still(_ keys: [KeyRowKey], cell: CGFloat) -> some View {
    let groups = KeyRowGroups(keys, key: layout.key, cell: cell)
    return HStack(spacing: .zero) {
      ForEach(state.caps(keys), id: \.key) { cap in
        KeyRowKeyFace(
          cap: cap,
          width: cell,
          height: layout.key,
          shift: groups.shift(cap.key),
          panel: state.panel != nil,
          send: send
        )
        .anchorPreference(key: AllKeysPlace.self, value: .bounds) { cap.key == .allKeys ? $0 : nil }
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
            KeyRowKeyFace(cap: cap, width: layout.cell, height: layout.key, panel: false) { _ in }
          }
        }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
