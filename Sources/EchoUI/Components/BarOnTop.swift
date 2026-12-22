import SwiftUI

/// Keeps a bar across the top wherever the system would stand it along the screen's side instead, as on the Duo's
/// outer display: set once for the window, so it never changes from page to page, and once for each sheet with the
/// system's bar, Settings and All Keys, which the window's own doesn't reach. A column at the side takes 84 of the
/// outer display's 466 points from a sideways Mac's picture, and in a sheet it narrows every row and puts the way
/// back on the wrong side, under the clock; a bar on top about 50 of its 678.
public struct BarOnTop: ViewModifier {
  /// Creates the modifier.
  public init() {}

  /// The content, its bar kept across the top.
  public func body(content: Content) -> some View {
    if #available(iOS 27.1, macOS 27.1, *) {
      content
        .toolbarVerticalBehavior(.disabled)
    } else {
      content
    }
  }
}

#if DEBUG
  #Preview("A page's bar") {
    NavigationStack {
      Colors.page
        .navigationTitle(PreviewStates.mobileSettings.title)
    }
    .modifier(BarOnTop())
  }
#endif
