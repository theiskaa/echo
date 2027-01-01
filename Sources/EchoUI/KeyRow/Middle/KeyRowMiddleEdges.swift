import SwiftUI

/// The edges of a middle of the keys row that scrolls: a key cut there fading (``KeysCut``), the edge shaded where more
/// wait past it (``KeysWaiting``), and its latches pinned over them (``KeyRowPins``).
struct KeyRowMiddleEdges: ViewModifier {
  /// The middle's keys, in order.
  let keys: [KeyRowKey]
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// How far the middle is scrolled. A binding, so that as it scrolls only the edges are drawn again, not the keys.
  @Binding var offset: CGFloat
  let send: (KeyRowEvent) -> Void

  func body(content: Content) -> some View {
    content
      .mask { mask }
      .overlay { marks }
  }

  // What shows over the keys at the edges: the pins, and the shade where there is none.
  private var marks: some View {
    HStack(spacing: .zero) {
      pinned(pins.leading, dotted: pins.more && pins.trailing.isEmpty)
      KeysWaiting(shows: cut.waitsBefore && pins.leading.isEmpty, edge: .leading)
      Spacer(minLength: .zero)
      KeysWaiting(shows: cut.waitsAfter && pins.trailing.isEmpty, edge: .trailing)
      pinned(pins.trailing.reversed(), dotted: pins.more && !pins.trailing.isEmpty)
    }
  }

  private func pinned(_ keys: [KeyRowKey], dotted: Bool) -> some View {
    HStack(spacing: .zero) {
      ForEach(state.caps(keys), id: \.key) { cap in
        KeyRowKeyFace(cap: cap, width: pitch, height: layout.key, panel: state.panel != nil, send: send)
          .modifier(KeyRowDot(shows: dotted && cap.key == keys.last))
          // The key reads once, where it stands in the middle.
          .accessibilityHidden(true)
      }
    }
  }

  // The keys shown under the mask: none under a pin, and the one cut at an edge fading.
  private var mask: some View {
    HStack(spacing: .zero) {
      Color.clear
        .frame(width: CGFloat(pins.leading.count) * pitch)
      if pins.leading.isEmpty {
        KeysCut(cut: cut.leading, edge: .leading)
      }
      Color.black
      if pins.trailing.isEmpty {
        KeysCut(cut: cut.trailing, edge: .trailing)
      }
      Color.clear
        .frame(width: CGFloat(pins.trailing.count) * pitch)
    }
  }

  private var cut: KeyRowCut {
    KeyRowCut(count: keys.count, key: pitch, offset: offset, view: view)
  }

  private var pins: KeyRowPins {
    KeyRowPins.of(
      keys,
      latches: state.latches,
      key: pitch,
      offset: offset,
      view: view,
      whole: layout.whole
    )
  }

  private var view: CGFloat {
    CGFloat(layout.whole) * pitch
  }

  // A key's width in it: a cell, as on every card.
  private var pitch: CGFloat {
    layout.cell
  }
}

#if DEBUG
  #Preview("A phone's own keys scrolled half a key, those at the edges fading") {
    let row = PreviewStates.keyRow
    let layout = PreviewStates.phoneLayout(row)
    let keys = layout.page(swapped: false)
    HStack(spacing: .zero) {
      ForEach(row.caps(keys), id: \.key) { cap in
        KeyRowKeyFace(cap: cap, width: layout.cell, height: layout.key, panel: false) { _ in }
      }
    }
    .offset(x: -layout.cell / 2)
    .frame(width: CGFloat(layout.whole) * layout.cell, alignment: .leading)
    .modifier(
      KeyRowMiddleEdges(keys: keys, layout: layout, state: row, offset: .constant(layout.cell / 2)) { _ in }
    )
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
