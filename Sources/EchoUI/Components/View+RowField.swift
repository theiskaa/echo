import SwiftUI

extension View {
  /// Sets a text field as a group's row holds it: plain, so the group is its ground, uncorrected, as a name or an
  /// address is, and in running text's type.
  ///
  /// - Returns: The field, as a row holds it.
  func rowField() -> some View {
    textFieldStyle(.plain)
      .autocorrectionDisabled()
      .font(Typography.body)
  }
}
