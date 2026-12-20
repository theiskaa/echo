import EchoUI
import SwiftUI

/// The window's keys row with ⌘'s slide where its middle scrolls (``KeyRowSlide``): the slide over the whole window,
/// and where it meets the key, for the row to find; and the watch of fingers on the keys pressed as they are touched
/// (``KeyRowFingersWatch``), and where it meets them. Nothing on a Mac.
struct KeyRowSliding: ViewModifier {
  @State private var feed = KeyRowSlideFeed()
  @State private var presses = KeyRowPressFeed()

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .environment(\.keyRowSlideFeed, feed)
        .environment(\.keyRowPressFeed, presses)
        .gesture(KeyRowSlide(feed: feed))
        .background(KeyRowFingersWatch(feed: presses))
    #else
      content
    #endif
  }
}
