import SwiftUI

/// A part of a page that comes clear of the keyboard whole when a row's field in it has the keyboard, such as a field
/// with what is said under it, or with the button it is for and the note under that: the page that scrolls it
/// (``PageScroll``) brings this part into view rather than the field's row alone.
struct ClearOfKeyboard: ViewModifier {
  @State private var id = UUID()

  func body(content: Content) -> some View {
    content
      .id(id)
      .transformPreference(FocusedRowField.self) { field in
        if field != nil {
          field = id
        }
      }
  }
}
