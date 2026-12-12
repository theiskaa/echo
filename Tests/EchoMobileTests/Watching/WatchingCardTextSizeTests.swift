#if os(iOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct WatchingCardTextSizeTests {
    // The foot of a zoomed picture on a phone held upright.
    private let narrow: CGFloat = 280

    @Test(
      "at the largest text sizes the pill keeps to the width it is offered, so Take Control stays on screen",
      arguments: [DynamicTypeSize.xxxLarge, .accessibility3, .accessibility5]
    )
    func pillAtLargeText(size: DynamicTypeSize) throws {
      let card = WatchingCardState(title: "Watching Studio", detail: "", take: "Take Control", keys: "⌘ /")
      let pill = WatchingCard(card: card, look: .pill) {}
        .environment(\.dynamicTypeSize, size)
      let renderer = ImageRenderer(content: pill)
      renderer.proposedSize = ProposedViewSize(width: narrow, height: nil)
      let image = try #require(renderer.cgImage)
      #expect(CGFloat(image.width) / renderer.scale <= narrow)
    }
  }
#endif
