import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, each with its name under its
/// symbol, in balanced lines of equal cells on glass (``KeyRowFit/tray(_:cells:)``): across a phone's whole row, and no
/// wider than its cells on a wide one. A line of words alone, as the F-keys, is a key's height; a line with a name
/// under a symbol, taller. Its keys press as the row's do. Where its lines stand taller than the room above the row,
/// as at the largest text on a phone, it stands as tall as the room and its lines scroll, and there a key's press
/// waits for its lift or its hold, as in a middle of the row that scrolls (``KeyRowTouch``), so a scroll presses none.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's width (``KeyRowFit/trayCell(width:key:lines:)``).
  let cell: CGFloat
  /// Each line's height, in order.
  let heights: [CGFloat]
  /// The most it stands tall, its padding included; no most where it isn't told.
  var most = CGFloat.infinity
  /// Where what its keys' touches make goes, while its lines scroll.
  let send: (KeyRowEvent) -> Void
  /// A key at a height, telling its touch where it is given, as it is while the lines scroll.
  @ViewBuilder let key: (KeyRowKey, CGFloat, KeyRowWaiting?) -> Key
  @State private var touch = KeyRowTouch()
  @State private var phase = ScrollPhase.idle

  var body: some View {
    Group {
      if whole > most {
        ScrollView(.vertical) {
          keys(waiting)
        }
        .scrollIndicators(.automatic)
        .onScrollPhaseChange { _, now in
          phase = now
        }
        .frame(width: wide, height: max(most, .zero))
        .clipShape(.rect(cornerRadius: KeyRowLayout.trayCorner))
      } else {
        keys(nil)
      }
    }
    .glassCardApart(radius: KeyRowLayout.trayCorner)
  }

  // Its lines, padded, each key telling its touch where `waiting` is given.
  private func keys(_ waiting: KeyRowWaiting?) -> some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          let height = self.height(index)
          ForEach(lines[index], id: \.self) { item in
            key(item, height, waiting)
              .frame(width: cell, height: height)
          }
        }
      }
    }
    .padding(KeyRowLayout.padding)
  }

  // Where its keys tell their touches while its lines scroll, each key's its own.
  private var waiting: KeyRowWaiting {
    KeyRowWaiting(
      land: { key in
        touch.land(key, moving: phase != .idle, cut: false)
          .forEach(send)
      },
      stay: { key in
        touch.stayed(key)
          .forEach(send)
      },
      lift: { key in
        touch.lift(key, moving: phase != .idle, cut: false)
          .events
          .forEach(send)
      },
      end: { key in
        touch.end(key)
          .forEach(send)
      }
    )
  }

  // Its lines' height together, its padding included.
  private var whole: CGFloat {
    lines.indices
      .map(height)
      .reduce(KeyRowLayout.padding * 2, +)
  }

  // Its width, its padding included: its first line is as long as any.
  private var wide: CGFloat {
    CGFloat(lines.first?.count ?? .zero) * cell + KeyRowLayout.padding * 2
  }

  // The height of the line at `index`; a line past the heights told takes the last.
  private func height(_ index: Int) -> CGFloat {
    index < heights.count ? heights[index] : heights.last ?? .zero
  }
}

#if DEBUG
  #Preview("More's keys at a phone's width") {
    let width = PreviewStates.phoneWidth
    let lines = KeyRowFit.tray(
      PreviewStates.keyRowMore.tray,
      cells: KeyRowFit.trayColumns(width: width, key: KeyRowLayout.key)
    )
    let cell = KeyRowFit.trayCell(width: width, key: KeyRowLayout.key, lines: lines)
    let heights = lines.map { line in
      let named = PreviewStates.keyRow.caps(line)
        .contains { $0.calloutName != nil }
      return KeyRowFit.trayLine(key: KeyRowLayout.key, named: named)
    }
    KeyRowTray(lines: lines, cell: cell, heights: heights, send: { _ in }) { key, height, _ in
      KeyRowKeyFace(cap: PreviewStates.keyRowCap(key), width: cell, height: height, inTray: true) { _ in }
    }
    .frame(width: width)
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
