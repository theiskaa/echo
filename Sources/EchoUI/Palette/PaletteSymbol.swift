import SwiftUI

/// A symbol in the command palette's column, as All Keys sets its own: one weight at its words' size, centred in a
/// column that grows with the text up to the accessibility sizes, where the names take the room instead.
struct PaletteSymbol: View {
  /// The SF Symbol.
  let name: String
  /// Its colour.
  let style: Color
  /// Its size, as the words beside it: a row's, or the card's search field's, which is larger.
  var font = Typography.body
  @ScaledMetric(relativeTo: .body) private var column = PaletteLayout.symbol

  var body: some View {
    Image(systemName: name)
      .font(font)
      .imageScale(.medium)
      .symbolRenderingMode(.monochrome)
      .foregroundStyle(style)
      .frame(width: column, height: column)
      .dynamicTypeSize(...PaletteLayout.largestSymbolType)
      .accessibilityHidden(true)
  }
}
