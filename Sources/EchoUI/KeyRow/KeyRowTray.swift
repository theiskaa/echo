import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, in balanced lines of equal cells
/// spread across glass as wide as the row (``KeyRowFit/tray(_:cells:)``). Its keys press as the row's do.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's height.
  let side: CGFloat
  /// A cell's width (``KeyRowFit/trayCell(width:lines:)``).
  let cell: CGFloat
  @ViewBuilder let key: (KeyRowKey) -> Key

  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        KeyRowBlocks(blocks: [lines[index]], side: side) { item in
          key(item)
            .frame(width: cell)
        }
      }
    }
    .padding(KeyRowLayout.padding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glassCard(radius: KeyRowLayout.trayCorner)
  }
}
