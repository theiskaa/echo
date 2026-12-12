import SwiftUI

/// More's tray above the keys row: More's keys in the person's order, then Customize, in balanced lines of equal cells
/// spread across glass as wide as the row (``KeyRowFit/tray(_:cells:)``). Its keys press as the row's do.
struct KeyRowTray<Key: View>: View {
  /// Its lines.
  let lines: [[KeyRowKey]]
  /// A cell's width (``KeyRowFit/trayCell(width:key:lines:)``).
  let cell: CGFloat
  @ViewBuilder let key: (KeyRowKey) -> Key

  var body: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(lines.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          ForEach(lines[index], id: \.self) { item in
            key(item)
              .frame(width: cell)
          }
        }
      }
    }
    .padding(KeyRowLayout.padding)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glassCard(radius: KeyRowLayout.trayCorner)
  }
}

#if DEBUG
  #Preview("More's keys at a phone's width") {
    let width = PreviewStates.phoneWidth
    let cells = KeyRowFit.slots(width: width, key: KeyRowLayout.key)
    let lines = KeyRowFit.tray(PreviewStates.keyRowMore.tray, cells: cells)
    KeyRowTray(lines: lines, cell: KeyRowFit.trayCell(width: width, key: KeyRowLayout.key, lines: lines)) { key in
      KeyRowGlyph(face: PreviewStates.keyRowCap(key).face)
        .frame(height: KeyRowFit.key(KeyRowLayout.key))
    }
    .frame(width: width)
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
