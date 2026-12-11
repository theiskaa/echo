import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, in lines as many cells wide as
/// the row, on glass as wide as it. Its keys press as the row's do.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's height.
  let side: CGFloat
  @ViewBuilder let key: (KeyRowKey) -> Key

  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        KeyRowBlocks(blocks: [lines[index]], side: side, key: key)
      }
    }
    .padding(KeyRowLayout.padding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glassCard(radius: KeyRowLayout.trayCorner)
  }
}
