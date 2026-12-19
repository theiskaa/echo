#if os(iOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct WatchingBarTextSizeTests {
    // The foot of the picture's room on the narrowest phone held upright.
    private let narrow: CGFloat = 304
    private let cards = KeyRowCards(left: [.escape], middle: [.command, .shift], right: [.more, .keyboard])

    @Test(
      "at the largest text sizes the bar keeps to its width and the row's height, so Take Control stays on screen",
      arguments: [DynamicTypeSize.xxxLarge, .accessibility3, .accessibility5]
    )
    func barAtLargeText(size: DynamicTypeSize) throws {
      for actions in [nil, "Actions"] {
        let bar = WatchingBarState(
          note: "Your touches stay here",
          take: "Take Control",
          keys: "⌘ /",
          cards: cards,
          actions: actions
        )
        let drawn = try drawn(bar, at: size)
        #expect(drawn.width <= narrow)
        #expect(drawn.height <= KeyRowFit.height(key: KeyRowLayout.keyMost))
      }
    }

    // How big the bar draws at a text size, offered the narrow room; one that draws nothing fails.
    private func drawn(_ bar: WatchingBarState, at size: DynamicTypeSize) throws -> CGSize {
      let view = WatchingBar(bar: bar, take: {}, actions: {})
        .environment(\.dynamicTypeSize, size)
      let renderer = ImageRenderer(content: view)
      renderer.proposedSize = ProposedViewSize(width: narrow, height: nil)
      let image = try #require(renderer.cgImage)
      return CGSize(width: CGFloat(image.width) / renderer.scale, height: CGFloat(image.height) / renderer.scale)
    }
  }
#endif
