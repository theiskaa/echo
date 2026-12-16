import SwiftUI

/// A symbol in the command palette's column, as All Keys sets its own: one size and weight, centred in a column that
/// grows with the text up to the accessibility sizes, where the names take the room instead.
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
      .frame(width: column, height: column)
      .dynamicTypeSize(...PaletteLayout.largestSymbolType)
      .accessibilityHidden(true)
  }
}
