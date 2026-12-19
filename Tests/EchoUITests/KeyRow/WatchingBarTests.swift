import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct WatchingBarTests {
  // A row of one key on the left, six in the middle, More, the arrows and the Keyboard key, with no shortcut page.
  private let cards = KeyRowCards(
    left: [.escape],
    middle: [.command, .shift, .option, .control, .tab, .paste],
    right: [.more, .arrows, .keyboard]
  )
  // The foot of the picture's room on a phone held upright, and on an upright iPad.
  private let phone: CGFloat = 386
  private let pad: CGFloat = 804

  @Test("the bar stands as wide as the row's cards stand together, centred, where they fit, a lone left key a circle")
  func spanWhereCardsFit() {
    let layout = KeyRowFit.layout(width: pad, key: KeyRowLayout.key, cards: cards)
    #expect(!layout.scrolls)
    let cell = KeyRowLayout.cell
    let together =
      KeyRowFit.card(1, cell: KeyRowLayout.key) + KeyRowFit.card(6 + 1, cell: cell)
      + KeyRowFit.card(2, cell: cell + KeyRowLayout.toolExtra)
      + KeyRowLayout.cardGap * 2
    #expect(layout.span(in: pad) == together)
  }

  @Test("the bar spans the whole row where the middle scrolls, as the side cards stand at the row's ends")
  func spanWhereMiddleScrolls() {
    let narrow = KeyRowFit.layout(width: 280, key: KeyRowLayout.key, cards: cards)
    #expect(narrow.scrolls)
    #expect(narrow.span(in: 280) == 280)
  }

  @Test("the bar's glass turns into the middle, More's alone too, else the right card")
  func glassTurnsIntoWidestCard() {
    #expect(KeyRowFit.layout(width: pad, key: KeyRowLayout.key, cards: cards).widest == .middle)
    let more = KeyRowCards(left: [], middle: [], right: [.more, .keyboard])
    #expect(KeyRowFit.layout(width: pad, key: KeyRowLayout.key, cards: more).widest == .middle)
    let tools = KeyRowCards(left: [], middle: [], right: [.arrows, .keyboard])
    #expect(KeyRowFit.layout(width: pad, key: KeyRowLayout.key, cards: tools).widest == .right)
  }

  @Test("the bar is exactly as tall as the keys row at a phone's width and an iPad's, so the picture never moves")
  func heightIsTheRows() throws {
    let bar = WatchingBarState(note: "Your touches stay here", take: "Take Control", cards: cards)
    let row = PreviewStates.keyRow
    for width in [phone, pad] {
      let drawnBar = try size(of: WatchingBar(bar: bar, take: {}, actions: {}), offered: width)
      let drawnRow = try size(of: KeyRow(state: row) { _ in }, offered: width)
      #expect(drawnBar.height == drawnRow.height)
      #expect(drawnBar.height == KeyRowFit.height(key: KeyRowLayout.key))
      #expect(drawnBar.width == width)
    }
  }

  @Test("the bar keeps to its width however narrow, with the shortcut beside Take Control")
  func narrowKeepsItsButton() throws {
    let bar = WatchingBarState(note: "Your touches stay here", take: "Take Control", keys: "⌘ /", cards: cards)
    #expect(try size(of: WatchingBar(bar: bar, take: {}, actions: {}), offered: 200).width <= 200)
  }

  @Test("with Actions in it the bar keeps to its width and the row's height however narrow, reconnecting or not")
  func actionsKeepsItsWidth() throws {
    var bar = WatchingBarState(
      note: "Your touches stay here",
      take: "Take Control",
      keys: "⌘ /",
      cards: cards,
      actions: "Actions"
    )
    for width in [200, phone] {
      let live = try size(of: WatchingBar(bar: bar, take: {}, actions: {}), offered: width)
      #expect(live.width <= width)
      #expect(live.height == KeyRowFit.height(key: KeyRowLayout.key))
      bar.reconnecting = true
      #expect(try size(of: WatchingBar(bar: bar, take: {}, actions: {}), offered: width) == live)
      bar.reconnecting = false
    }
  }

  // How big a view draws, offered a width; a view that draws nothing fails the test.
  private func size(of view: some View, offered: CGFloat) throws -> CGSize {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    let image = try #require(renderer.cgImage)
    return CGSize(width: CGFloat(image.width) / renderer.scale, height: CGFloat(image.height) / renderer.scale)
  }
}
