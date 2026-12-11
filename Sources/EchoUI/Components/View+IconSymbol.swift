import SwiftUI

extension View {
  /// Sets the symbols in the view as an icon's face wears them: filled, in white, at one weight.
  ///
  /// - Parameter size: The symbols' size.
  /// - Returns: The view, its symbols set.
  func iconSymbol(size: CGFloat) -> some View {
    symbolVariant(.fill)
      .font(.system(size: size, weight: IconLayout.iconSymbolWeight))
      .foregroundStyle(Palette.onAccent)
  }
}
