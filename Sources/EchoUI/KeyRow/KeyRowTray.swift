import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, each with its name under its
/// symbol, in balanced lines of equal cells on glass (``KeyRowFit/tray(_:cells:)``): across a phone's whole row, and no
/// wider than its cells on a wide one. A line of words alone, as the F-keys, is a key's height; a line with a name
/// under a symbol, taller. Its keys press as the row's do.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's width (``KeyRowFit/trayCell(width:key:lines:)``).
  let cell: CGFloat
  /// Each line's height, in order.
  let heights: [CGFloat]
  /// A key at a height.
  @ViewBuilder let key: (KeyRowKey, CGFloat) -> Key

  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          let height = index < heights.count ? heights[index] : heights.last ?? .zero
          ForEach(lines[index], id: \.self) { item in
            key(item, height)
              .frame(width: cell, height: height)
          }
        }
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: KeyRowLayout.trayCorner)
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
    KeyRowTray(lines: lines, cell: cell, heights: heights) { key, height in
      KeyRowKeyFace(cap: PreviewStates.keyRowCap(key), width: cell, height: height, haptics: false, inTray: true) { _ in
      }
    }
    .frame(width: width)
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
