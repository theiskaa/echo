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
      #expect(try width(of: card, at: size) <= narrow)
      // Take Control's words still show: alone in the pill, they make it wider than its symbol alone does.
      var untitled = card
      untitled.title = ""
      var wordless = untitled
      wordless.take = ""
      #expect(try width(of: untitled, at: size) > (try width(of: wordless, at: size)))
    }

    // How wide the pill draws for `card` at a text size, offered the narrow room; one that draws nothing fails.
    private func width(of card: WatchingCardState, at size: DynamicTypeSize) throws -> CGFloat {
      let pill = WatchingCard(card: card, look: .pill) {}
        .environment(\.dynamicTypeSize, size)
      let renderer = ImageRenderer(content: pill)
      renderer.proposedSize = ProposedViewSize(width: narrow, height: nil)
      let image = try #require(renderer.cgImage)
      return CGFloat(image.width) / renderer.scale
    }
  }
#endif
