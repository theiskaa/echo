import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct WatchingCardTests {
  // A narrow room: the foot of a zoomed picture on a phone held upright.
  private let narrow: CGFloat = 280
  // A long name, and the shortcut beside Take Control, as once a hardware keyboard was used.
  private let card = WatchingCardState(
    title: "Watching the Studio Mac Pro in the Back Room Upstairs",
    detail: "",
    take: "Take Control",
    keys: "⌘ /"
  )

  @Test("the pill keeps to the width it is offered however long the Mac's name, so Take Control is never pushed off")
  func pillKeepsItsButton() throws {
    let pill = WatchingCard(card: card, look: .pill) {}
    #expect(try width(of: pill, offered: narrow) <= narrow)
  }

  @Test("Take Control in the room is as wide as its button's width, its edges included")
  func roomButtonWidth() throws {
    let button = Button("Take Control") {}
      .buttonStyle(.capsule(.primary, .page, width: WatchingCardLayout.button))
    #expect(try width(of: button, offered: 1_000) == WatchingCardLayout.button)
  }

  // How wide a view draws, offered a width; a view that draws nothing fails the test.
  private func width(of view: some View, offered: CGFloat) throws -> CGFloat {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    let image = try #require(renderer.cgImage)
    return CGFloat(image.width) / renderer.scale
  }
}
