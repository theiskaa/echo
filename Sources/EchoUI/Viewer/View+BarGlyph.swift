import SwiftUI

extension View {
  /// A symbol as one of the buttons a narrow bar ends with: in the bar's font, at the middle of a finger's square that
  /// takes the touch, so every button of the group has one size whatever its symbol's width.
  ///
  /// - Returns: The symbol in its square.
  func barGlyph() -> some View {
    font(Typography.barGlyph)
      .frame(width: ViewerLayout.barButton, height: ViewerLayout.barButton)
      .contentShape(Rectangle())
  }
}
