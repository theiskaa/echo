import SwiftUI

/// A symbol in the command palette's column, the field's glyph included, or an app's icon in its place: one weight at
/// its words' size, centred in a column that grows with the text. Whoever places it caps its text size at
/// ``PaletteLayout/largestSymbolType``, so the column stops growing too, and the names take the room at the
/// accessibility sizes.
struct PaletteSymbol: View {
  /// The SF Symbol.
  let name: String
  /// The icon that takes its place, as wide as the column; nil for none.
  var icon: CGImage?
  /// Its colour.
  let style: Color
  @ScaledMetric(relativeTo: .body) private var column = PaletteLayout.symbol

  var body: some View {
    ZStack {
      if let icon {
        Image(decorative: icon, scale: 1)
          .resizable()
          .interpolation(.high)
          // No taller than the symbol it takes the place of, so no row grows as its icon comes.
          .frame(width: column, height: column)
          .padding(.vertical, -column / 2)
          .transition(.opacity)
      } else {
        symbol
          .transition(.opacity)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: icon == nil)
    .frame(width: column)
    .accessibilityHidden(true)
  }

  private var symbol: some View {
    DeviceSymbol(name: name)
      .font(Typography.body)
      .imageScale(.medium)
      .symbolRenderingMode(.monochrome)
      .foregroundStyle(style)
  }
}

#if DEBUG
  #Preview("Rows' symbols, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.m) {
        ForEach(PreviewStates.palette.rows.prefix(4)) { row in
          PaletteSymbol(name: row.symbol, style: Colors.secondaryLabel)
        }
      }
      .padding()
    }
  }
#endif
