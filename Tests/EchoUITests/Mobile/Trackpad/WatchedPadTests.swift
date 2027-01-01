import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct WatchedPadTests {
  @Test("a low pad says only what it is: its symbol goes first, then how to use it")
  func lowPad() throws {
    let whole = try height(on: PadStatsLayout.symbolRoom)
    let words = try height(on: PadStatsLayout.wordsRoom)
    let title = try height(on: PadStatsLayout.wordsRoom / 2)
    #expect(whole - words == WatchingBarLayout.deckTile + WatchingBarLayout.deckTileGap)
    #expect(whole <= PadStatsLayout.symbolRoom)
    #expect(words <= PadStatsLayout.wordsRoom)
    #expect(title < words)
  }

  // How tall it draws on a phone's pad of a height; one that draws nothing fails.
  private func height(on pad: CGFloat) throws -> CGFloat {
    let renderer = ImageRenderer(content: WatchedPad(bar: PreviewStates.watchingBar, room: pad, take: nil))
    renderer.proposedSize = ProposedViewSize(width: PreviewStates.phoneWidth, height: pad)
    let image = try #require(renderer.cgImage)
    return CGFloat(image.height) / renderer.scale
  }
}
