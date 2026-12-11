import SwiftUI

/// A section's icon before its row's name, as on the settings sheet's first page and in a form's rows.
enum IconLayout {
  /// A section's icon before its row's name, as on Settings' first page: its side, which grows with text; its
  /// symbol's size as a share of the side, so the two grow together; and the symbol's weight, one for every section.
  static let icon: CGFloat = 29
  static let iconSymbolShare: CGFloat = 0.6
  static let iconSymbolWeight = Font.Weight.medium
}
