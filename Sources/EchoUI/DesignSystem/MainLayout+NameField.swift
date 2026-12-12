import SwiftUI

extension MainLayout {
  /// The most the field for this device's name takes across over Open on a Mac's page: as wide as Open at its least,
  /// and the whole page once text is at an accessibility size, where a name is cut in less.
  ///
  /// - Parameter textSize: The person's text size.
  /// - Returns: The most it takes; nil for the page's width.
  static func nameField(at textSize: DynamicTypeSize) -> CGFloat? {
    textSize.isAccessibilitySize ? nil : nameField
  }
}
