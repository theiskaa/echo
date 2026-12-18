import SwiftUI

/// A symbol in the command palette's column, the field's glyph included: one weight at its words' size, centred in a
/// column that grows with the text. Whoever places it caps its text size at ``PaletteLayout/largestSymbolType``, so
/// the column stops growing too, and the names take the room at the accessibility sizes.
struct PaletteSymbol: View {
  /// The SF Symbol.
  let name: String
  /// Its colour.
  let style: Color
  @ScaledMetric(relativeTo: .body) private var column = PaletteLayout.symbol

  var body: some View {
    Image(systemName: name)
      .font(Typography.body)
      .imageScale(.medium)
      .symbolRenderingMode(.monochrome)
      .foregroundStyle(style)
      .frame(width: column)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Rows' symbols, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.m) {
        ForEach(PreviewStates.palette.rows.prefix(4)) { row in
          PaletteSymbol(name: row.symbol, style: Palette.secondaryLabel)
        }
      }
      .padding()
    }
  }
#endif
