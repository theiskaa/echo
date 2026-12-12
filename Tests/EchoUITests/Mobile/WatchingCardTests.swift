import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct WatchingCardTests {
  // A narrow room: a phone held sideways and zoomed, at a large text size.
  private let narrow: CGFloat = 280

  @Test("the pill keeps to the width it is offered however long the Mac's name, so Take Control is never pushed off")
  func pillKeepsItsButton() {
    let card = WatchingCardState(
      title: "Watching the Studio Mac Pro in the Back Room Upstairs",
      detail: "",
      take: "Take Control",
      keys: "⌘ /"
    )
    let pill = WatchingCard(card: card, look: .pill) {}
    #expect(width(of: pill, offered: narrow) <= narrow)
  }

  @Test("Take Control in the room is as wide as its button's width, its edges included")
  func roomButtonWidth() {
    let button = Button("Take Control") {}
      .buttonStyle(.capsule(.primary, .page, width: WatchingCardLayout.button))
    #expect(width(of: button, offered: 1_000) == WatchingCardLayout.button)
  }

  // How wide a view draws, offered a width.
  private func width(of view: some View, offered: CGFloat) -> CGFloat {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    return renderer.cgImage.map { CGFloat($0.width) / renderer.scale } ?? .zero
  }
}
