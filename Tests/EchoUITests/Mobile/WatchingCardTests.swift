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

  @Test("Take Control in the pill is a large button, a whole finger tall on iOS, so it reads as the main action")
  func pillButtonHeight() throws {
    let pill = WatchingCard(card: card, look: .pill) {}
    let least = ControlLayout.largeButton + WatchingCardLayout.pillPadding * 2
    #expect(try size(of: pill, offered: 1_000).height >= least)
  }

  // How wide a view draws, offered a width; a view that draws nothing fails the test.
  private func width(of view: some View, offered: CGFloat) throws -> CGFloat {
    try size(of: view, offered: offered).width
  }

  // How big a view draws, offered a width; a view that draws nothing fails the test.
  private func size(of view: some View, offered: CGFloat) throws -> CGSize {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    let image = try #require(renderer.cgImage)
    return CGSize(width: CGFloat(image.width) / renderer.scale, height: CGFloat(image.height) / renderer.scale)
  }
}
