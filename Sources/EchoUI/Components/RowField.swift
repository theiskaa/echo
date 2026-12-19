import SwiftUI

/// A text field as a group's row holds it: plain, so the group is its ground, uncorrected, as a name or an address is,
/// and in running text's type. It stands the row's whole height, through the row's inset, so a touch anywhere on that
/// height puts the keyboard up, and a page that scrolls it (``PageScroll``) brings the whole row clear of the keyboard.
/// Where its text is taller than a row, as at a large text size, the row's inset stays above and below the text.
struct RowField: ViewModifier {
  @Environment(\.formLook) private var look
  @FocusState private var focused: Bool
  @State private var id = UUID()

  func body(content: Content) -> some View {
    content
      .textFieldStyle(.plain)
      .autocorrectionDisabled()
      .font(Typography.body)
      .focused($focused)
      .padding(EdgeInsets(top: look.rowInset.top, leading: 0, bottom: look.rowInset.bottom, trailing: 0))
      .frame(minHeight: look.rowHeight)
      .contentShape(Rectangle())
      .onTapGesture { focused = true }
      .padding(EdgeInsets(top: -look.rowInset.top, leading: 0, bottom: -look.rowInset.bottom, trailing: 0))
      .id(id)
      .preference(key: FocusedRowField.self, value: focused ? id : nil)
  }
}
