import SwiftUI

/// Scrolls a page as little as brings the field that has the keyboard clear of it, the whole row or the part of the
/// page that goes with it (``FocusedRowField``, ``ClearOfKeyboard``): by itself the system brings only the line that is
/// typed in into sight.
struct RevealsField: ViewModifier {
  @State private var focused: UUID?

  func body(content: Content) -> some View {
    ScrollViewReader { scroller in
      content
        .onPreferenceChange(FocusedRowField.self) { focused = $0 }
        // The room shrinks as the keyboard comes up, and what the page draws in it may then be shorter: told once both
        // are laid out, as a scroll begun before that ends short of the field or past it.
        .onScrollGeometryChange(for: [CGFloat].self) { page in
          [page.containerSize.height, page.contentInsets.top, page.contentInsets.bottom, page.contentSize.height]
        } action: { _, _ in
          reveal(with: scroller)
        }
        // The field the keyboard came up for may move between rows.
        .onChange(of: focused) { reveal(with: scroller) }
    }
  }

  private func reveal(with scroller: ScrollViewProxy) {
    guard let focused else {
      return
    }
    withAnimation {
      scroller.scrollTo(focused)
    }
  }
}
