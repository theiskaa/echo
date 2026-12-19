import EchoUI
import SwiftUI

/// The window's keys row with ⌘'s slide where its middle scrolls (``KeyRowSlide``): the slide over the whole window,
/// and where it meets the key, for the row to find. Nothing on a Mac.
struct KeyRowSliding: ViewModifier {
  @State private var feed = KeyRowSlideFeed()

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .environment(\.keyRowSlideFeed, feed)
        .gesture(KeyRowSlide(feed: feed))
    #else
      content
    #endif
  }
}
