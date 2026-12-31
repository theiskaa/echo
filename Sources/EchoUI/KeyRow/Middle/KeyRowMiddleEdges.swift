import SwiftUI

/// The edges of a middle of the keys row that scrolls: the keys cut there fading as they scroll, and its latches
/// pinned over them (``KeyRowPins``).
struct KeyRowMiddleEdges: ViewModifier {
  /// The middle's keys, in order.
  let keys: [KeyRowKey]
  let layout: KeyRowFit.Layout
  let state: KeyRowState
  /// How far the middle is scrolled. A binding, so that as it scrolls only the edges are drawn again, not the keys.
  @Binding var offset: CGFloat
  let send: (KeyRowEvent) -> Void
  @Environment(\.colorSchemeContrast) private var contrast

  func body(content: Content) -> some View {
    content
      .mask { mask }
      .overlay { marks }
  }

  // What shows over the keys at the edges: the pins.
  private var marks: some View {
    HStack(spacing: .zero) {
      pinned(pins.leading, dotted: pins.more && pins.trailing.isEmpty)
      Spacer(minLength: .zero)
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

  // The keys shown under the mask: none under a pin, each cut key fading to its edge or, under Increase Contrast,
  // left out.
  private var mask: some View {
    HStack(spacing: .zero) {
      Color.clear
        .frame(width: CGFloat(pins.leading.count) * pitch)
      edge(leadingCut, from: .leading)
      Color.black
      edge(trailingCut, from: .trailing)
      Color.clear
        .frame(width: CGFloat(pins.trailing.count) * pitch)
    }
  }

  @ViewBuilder private func edge(_ room: CGFloat, from end: UnitPoint) -> some View {
    if contrast == .increased {
      Color.clear
        .frame(width: room)
    } else {
      LinearGradient(
        stops: [
          Gradient.Stop(color: .clear, location: .zero),
          Gradient.Stop(color: .black, location: min(KeyRowLayout.fade / max(room, 1), 1)),
        ],
        startPoint: end,
        endPoint: end == .leading ? .trailing : .leading
      )
      .frame(width: room)
    }
  }

  // The cut keys' room at each edge, none where a pin stands over it.
  private var leadingCut: CGFloat {
    pins.leading.isEmpty ? cut.leading : .zero
  }

  private var trailingCut: CGFloat {
    pins.trailing.isEmpty ? cut.trailing : .zero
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
