import SwiftUI

/// Keys of the keys row side by side, cell against cell, in blocks with a hairline on the edge two blocks share, which
/// takes no room: as between Esc and Tab and the modifiers, or between two groups sharing a line of More's tray.
struct KeyRowBlocks<Key: View>: View {
  let blocks: [[KeyRowKey]]
  /// A cell's height, which the hairline stands half of.
  let side: CGFloat
  @ViewBuilder let key: (KeyRowKey) -> Key

  var body: some View {
    HStack(spacing: .zero) {
      ForEach(blocks.indices, id: \.self) { index in
        HStack(spacing: .zero) {
          ForEach(blocks[index], id: \.self) { key($0) }
        }
        .overlay(alignment: .leading) {
          if index > .zero {
            Rectangle()
              .fill(Palette.keyRowLine)
              .frame(width: KeyRowLayout.hairline, height: side * KeyRowLayout.hairlineShare)
              .offset(x: -KeyRowLayout.hairline / 2)
              .accessibilityHidden(true)
          }
        }
      }
    }
  }
}
