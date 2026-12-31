import SwiftUI
import Testing

@testable import EchoUI

@MainActor
struct WatchingBarTests {
  @Test("in full screen the words under Take Control stay inside their card's round foot at every text size")
  func wordsInsideTheCard() {
    for key in [KeyRowLayout.key, KeyRowLayout.keyMost] {
      let width = RailLayout.width(key: key)
      let radius = width / 2
      let up = radius - width * WatchingBarLayout.railCardFoot
      let words = radius - WatchingBarLayout.railWordsInset
      #expect(words * words + up * up <= radius * radius)
    }
  }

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
    let bar = WatchingBarState(note: "Your touches stay here", take: "Take Control", cards: cards, actions: "Actions")
    let row = PreviewStates.keyRow
    for width in [phone, pad] {
      let drawnBar = try size(of: WatchingBar(bar: bar, take: {}, actions: {}), offered: width)
      let drawnRow = try size(of: KeyRow(state: row) { _ in }, offered: width)
      #expect(drawnBar.height == drawnRow.height)
      #expect(drawnBar.height == KeyRowFit.height(key: KeyRowLayout.key))
      #expect(drawnBar.width == width)
    }
  }

  // Before iOS 27 a view on glass drawn apart from any window comes out empty; on screen the pill is drawn.
  @available(iOS 27, *)
  @Test("Take Control's pill fills the row's span to its trailing edge, from after Actions")
  func pillFillsTheSpan() throws {
    let height = KeyRowFit.height(key: KeyRowLayout.key)
    for width in [phone, pad] {
      let layout = KeyRowFit.layout(width: width, key: KeyRowLayout.key, cards: cards)
      let span = layout.span(in: width)
      let edge = (width - span) / 2
      let bar = WatchingBarState(note: "", take: "Take Control", cards: cards, actions: "Actions")
      let filled = try filled(WatchingBar(bar: bar, take: {}, actions: {}), offered: width)
      #expect(abs(filled.lowerBound - (edge + height + KeyRowLayout.cardGap)) <= 1)
      #expect(abs(filled.upperBound - (width - edge)) <= 1)
    }
  }

  @Test("the bar keeps to its width and the row's height however narrow, reconnecting or not")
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

  // Where the longest filled run of the bar's middle line starts and ends, which is Take Control's pill.
  private func filled(_ view: some View, offered: CGFloat) throws -> ClosedRange<CGFloat> {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    let image = try #require(renderer.cgImage)
    var line = [UInt8](repeating: 0, count: image.width)
    let context = try #require(
      CGContext(
        data: &line,
        width: image.width,
        height: 1,
        bitsPerComponent: 8,
        bytesPerRow: image.width,
        space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
      )
    )
    context.draw(image, in: CGRect(x: 0, y: -image.height / 2, width: image.width, height: image.height))
    let opaque = line.map { $0 > 200 }
    var best = 0..<0
    var start = 0
    for (index, isOpaque) in opaque.enumerated() {
      start = isOpaque ? start : index + 1
      if index + 1 - start > best.count {
        best = start..<index + 1
      }
    }
    return CGFloat(best.lowerBound) / renderer.scale...CGFloat(best.upperBound) / renderer.scale
  }

  // How big a view draws, offered a width; a view that draws nothing fails the test.
  private func size(of view: some View, offered: CGFloat) throws -> CGSize {
    let renderer = ImageRenderer(content: view)
    renderer.proposedSize = ProposedViewSize(width: offered, height: nil)
    let image = try #require(renderer.cgImage)
    return CGSize(width: CGFloat(image.width) / renderer.scale, height: CGFloat(image.height) / renderer.scale)
  }
}
