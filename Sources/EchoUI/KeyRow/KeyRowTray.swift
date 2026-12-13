import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, each with its name under its
/// symbol, in balanced lines of equal cells on glass (``KeyRowFit/tray(_:cells:)``): across a phone's whole row, and no
/// wider than its cells on a wide one. Its keys press as the row's do.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's width (``KeyRowFit/trayCell(width:key:lines:)``).
  let cell: CGFloat
  /// A line's height (``KeyRowFit/trayLine(key:)``).
  let line: CGFloat
  @ViewBuilder let key: (KeyRowKey) -> Key

  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          ForEach(lines[index], id: \.self) { item in
            key(item)
              .frame(width: cell, height: line)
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
    KeyRowTray(lines: lines, cell: cell, line: KeyRowFit.trayLine(key: KeyRowLayout.key)) { key in
      KeyRowKeyFace(
        cap: PreviewStates.keyRowCap(key),
        width: cell,
        height: KeyRowFit.trayLine(key: KeyRowLayout.key),
        haptics: false,
        inTray: true
      ) { _ in }
    }
    .frame(width: width)
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
