import SwiftUI

extension View {
  /// Sets a text field as a group's row holds it (``RowField``).
  ///
  /// - Returns: The field, as a row holds it.
  func rowField() -> some View {
    modifier(RowField())
  }
}
