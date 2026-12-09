import SwiftUI

extension View {
  /// A field typed in on a page: plain, uncorrected, in body type, on the field's ground, as wide as the page's button.
  ///
  /// - Returns: The field, styled.
  func pageField() -> some View {
    textFieldStyle(.plain)
      .autocorrectionDisabled()
      .font(Typography.body)
      .padding(MainLayout.pageFieldInset)
      .background(FieldGround())
      .frame(width: MainLayout.pageField)
  }
}
