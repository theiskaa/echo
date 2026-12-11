import SwiftUI

/// Keeps the window's bar across its top wherever the system would stand it along the screen's side instead, as on
/// the Duo's outer display: set once, for the window, so it never changes from page to page. A column at the side
/// takes 84 of the outer display's 466 points from a sideways Mac's picture; a bar on top about 50 of its 678.
struct BarOnTop: ViewModifier {
  func body(content: Content) -> some View {
    if #available(iOS 27.1, macOS 27.1, *) {
      content
        .toolbarVerticalBehavior(.disabled)
    } else {
      content
    }
  }
}
