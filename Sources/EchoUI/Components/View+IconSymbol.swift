import SwiftUI

extension View {
  /// Sets the symbols in the view as an icon's face wears them: filled, in white, their lesser parts softer, with a
  /// hairline shadow under them.
  ///
  /// - Parameter size: The symbols' size.
  /// - Returns: The view, its symbols set.
  func iconSymbol(size: CGFloat) -> some View {
    symbolVariant(.fill)
      .symbolRenderingMode(.palette)
      .font(.system(size: size, weight: .semibold))
      .foregroundStyle(Palette.onAccent, Palette.onAccent.opacity(MobileLayout.iconSymbolSoft))
      .shadow(
        color: Palette.shadow.opacity(MobileLayout.iconSymbolShadow),
        radius: ControlLayout.hairline,
        y: ControlLayout.hairline
      )
  }
}
