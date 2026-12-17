import Testing

@testable import EchoUI

struct RailKeysTests {
  private let left: [KeyRowKey] = [.escape]
  private let middle: [KeyRowKey] = [.tab, .control, .option, .shift, .command, .paste]
  private let right: [KeyRowKey] = [.more, .arrows, .keyboard]

  // The person's keys of each line.
  private func mine(_ cards: RailKeys.Cards) -> [[KeyRowKey?]] {
    cards.keys.map { line in line.map(\.mine) }
  }

  // The shortcut keys of each line.
  private func shortcuts(_ cards: RailKeys.Cards) -> [[KeyRowKey?]] {
    cards.keys.map { line in line.map(\.shortcut) }
  }

  @Test("every key of the row's left card and middle stands in the keys' card, two to a line, in order, More last")
  func keysCard() {
    let cards = RailKeys.cards(left: left, middle: middle, right: right, side: .leading)
    #expect(mine(cards) == [[.escape, .tab], [.control, .option], [.shift, .command], [.paste]])
    #expect(cards.pinned.map(\.mine) == [.more])
  }

  @Test("each cell holds the favorite More swaps into it, the left card's keys the same on both pages")
  func swapCells() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .allKeys]
    let cards = RailKeys.cards(left: left, middle: [.tab, .shift], shortcuts: shortcuts, right: right, side: .leading)
    #expect(mine(cards) == [[.escape, .tab], [.shift]])
    #expect(self.shortcuts(cards) == [[.escape, .macCommand(.undo)], [.macCommand(.copy)]])
  }

  @Test("More's line stays in view, All Keys beside More on the shortcut keys' page and nothing there on the other")
  func pinned() {
    let favorites = (1...9)
      .map(KeyRowKey.function)
    let cards = RailKeys.cards(
      left: [],
      middle: middle,
      shortcuts: favorites + [.allKeys],
      right: right,
      side: .leading
    )
    #expect(cards.pinned == [RailCell(mine: .more, shortcut: .more), RailCell(mine: nil, shortcut: .allKeys)])
    let cells = cards.keys
      .joined()
    #expect(!cells.contains { $0.shortcut == .allKeys })
    #expect(cells.compactMap(\.shortcut) == favorites)
    let noMore = RailKeys.cards(left: [], middle: middle, shortcuts: [.allKeys], right: [.keyboard], side: .leading)
    #expect(noMore.pinned.isEmpty)
  }

  @Test("an odd count leaves the last key alone on its line")
  func odd() {
    let cards = RailKeys.cards(left: [], middle: [.tab, .control, .option], right: [.more, .keyboard], side: .leading)
    #expect(mine(cards) == [[.tab, .control], [.option]])
    #expect(cards.pinned.map(\.mine) == [.more])
    let alone = RailKeys.cards(left: [], middle: [.tab, .control, .option], right: [.keyboard], side: .leading)
    #expect(mine(alone) == [[.tab, .control], [.option]])
    #expect(alone.pinned.isEmpty)
  }

  @Test("with the rail on the left the keyboard's key stands at the screen's edge and the arrows toward the picture")
  func toolsLeft() {
    #expect(RailKeys.cards(left: left, middle: middle, right: right, side: .leading).tools == [.keyboard, .arrows])
  }

  @Test("with the rail on the right the tools swap columns, the keyboard's key again at the edge")
  func toolsRight() {
    #expect(RailKeys.cards(left: left, middle: middle, right: right, side: .trailing).tools == [.arrows, .keyboard])
  }

  @Test("an iPhone's Actions stands beside More, All Keys there on the favorites, the tools' card as it was")
  func actionsBesideMore() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .allKeys]
    let phone: [KeyRowKey] = [.more, .palette, .arrows, .keyboard]
    for side in [StageStand.Side.leading, .trailing] {
      let cards = RailKeys.cards(left: left, middle: middle, shortcuts: shortcuts, right: phone, side: side)
      let plain = RailKeys.cards(left: left, middle: middle, shortcuts: shortcuts, right: right, side: side)
      #expect(cards.pinned == [RailCell(mine: .more, shortcut: .more), RailCell(mine: .palette, shortcut: .allKeys)])
      #expect(cards.tools == plain.tools)
      #expect(cards.keys == plain.keys)
    }
  }

  @Test("with a hardware keyboard the arrows stand alone, and with the arrows hidden the keyboard's key")
  func loneTool() {
    #expect(RailKeys.cards(left: [], middle: middle, right: [.more, .arrows], side: .leading).tools == [.arrows])
    #expect(RailKeys.cards(left: [], middle: middle, right: [.more, .keyboard], side: .leading).tools == [.keyboard])
  }

  @Test("each page fills its own lines: the person's seven keys four, the left card's key and two favorites two")
  func filledLines() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .allKeys]
    let cards = RailKeys.cards(left: left, middle: middle, shortcuts: shortcuts, right: right, side: .leading)
    #expect(cards.filled(swapped: false) == 4)
    #expect(cards.filled(swapped: true) == 2)
  }

  @Test("a page swapped in rests where it last did, never past its last line with keys, and at the top the first time")
  func pageStart() {
    let fit = RailLines(line: KeyRowLayout.cell, shown: 1)
    #expect(fit.start(after: 3, filled: 4) == 3)
    #expect(fit.start(after: 3, filled: 2) == 1)
    #expect(fit.start(after: nil, filled: 2) == 0)
    let whole = RailLines(line: KeyRowLayout.key)
    #expect(whole.start(after: 3, filled: 4) == 0)
  }
}
