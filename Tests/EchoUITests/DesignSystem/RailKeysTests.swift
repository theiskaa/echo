import Testing

@testable import EchoUI

struct RailKeysTests {
  private let left: [KeyRowKey] = [.escape]
  private let middle: [KeyRowKey] = [.tab, .control, .option, .command, .shift, .paste]
  private let right: [KeyRowKey] = [.more, .arrows, .keyboard]

  @Test("every key of the row's left card and middle stands in the keys' card, a key to a line, in order")
  func keysCard() {
    let cards = rails(left: left, middle: middle, right: right)
    #expect(cards.keys.map(\.mine) == [.escape, .tab, .control, .option, .command, .shift, .paste])
    #expect(!cards.keys.contains { $0.mine == .more })
  }

  @Test("each cell holds the favorite More swaps into it, the left card's keys the same on both pages")
  func swapCells() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .allKeys]
    let cards = rails(left: left, middle: [.tab, .shift], shortcuts: shortcuts, right: right)
    #expect(cards.keys.map(\.mine) == [.escape, .tab, .shift])
    #expect(cards.keys.map(\.shortcut) == [.escape, .macCommand(.undo), .macCommand(.copy)])
  }

  @Test("the tools' card holds More, the arrows and the keyboard's key at the foot, the same on both pages")
  func toolsCard() {
    let cards = rails(left: left, middle: middle, right: right)
    #expect(cards.tools.map(\.mine) == [.more, .arrows, .keyboard])
    #expect(cards.tools.map(\.shortcut) == [.more, .arrows, .keyboard])
  }

  @Test("All Keys stands over More on the shortcut keys' page, not among the keys, and never in the tools without More")
  func allKeysOverMore() {
    let favorites = (1...9)
      .map(KeyRowKey.function)
    let cards = rails(left: [], middle: middle, shortcuts: favorites + [.allKeys], right: right)
    #expect(cards.tools.first == RailCell(mine: nil, shortcut: .allKeys))
    #expect(cards.tools[1] == RailCell(mine: .more, shortcut: .more))
    #expect(cards.keys.compactMap(\.shortcut) == favorites)
    let noMore = rails(left: [], middle: middle, shortcuts: [.allKeys], right: [.keyboard])
    #expect(noMore.tools == [RailCell(mine: .keyboard, shortcut: .keyboard)])
  }

  @Test("Actions, first on the row's left, stands over More, All Keys in its place on the favorites")
  func actionsOverMore() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .allKeys]
    let cards = rails(left: [KeyRowKey.palette] + left, middle: middle, shortcuts: shortcuts, right: right)
    let plain = rails(left: left, middle: middle, shortcuts: shortcuts, right: right)
    #expect(cards.tools.first == RailCell(mine: .palette, shortcut: .allKeys))
    #expect(cards.tools.dropFirst() == plain.tools.dropFirst())
    #expect(cards.keys == plain.keys)
  }

  @Test("the microphone stands right over More, under Actions, on both pages, and no more among the keys")
  func microphoneOverMore() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .allKeys]
    let row = [KeyRowKey.palette, .talk] + left
    let cards = rails(left: row, middle: middle, shortcuts: shortcuts, right: right)
    #expect(cards.tools.map(\.mine) == [.palette, .talk, .more, .arrows, .keyboard])
    #expect(cards.tools.map(\.shortcut) == [.allKeys, .talk, .more, .arrows, .keyboard])
    #expect(cards.keys == rails(left: left, middle: middle, shortcuts: shortcuts, right: right).keys)
  }

  @Test("with a hardware keyboard the arrows end the tools, and with the arrows hidden the keyboard's key")
  func lastTool() {
    let hardware = rails(left: [], middle: middle, right: [.more, .arrows])
    #expect(hardware.tools.map(\.mine) == [.more, .arrows])
    let noArrows = rails(left: [], middle: middle, right: [.more, .keyboard])
    #expect(noArrows.tools.map(\.mine) == [.more, .keyboard])
  }

  @Test("each page fills its own lines: the person's seven keys seven, the left card's key and two favorites three")
  func filledLines() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .allKeys]
    let cards = rails(left: left, middle: middle, shortcuts: shortcuts, right: right)
    #expect(cards.filled(swapped: false) == 7)
    #expect(cards.filled(swapped: true) == 3)
  }

  @Test("the keys' card is as tall as the page that shows, with no empty lines under it, and no taller than its room")
  func cardHeight() {
    let padding = KeyRowLayout.padding * 2
    let tall = [nil, 5, 9].map { shown in
      RailLines(line: 40, shown: shown)
        .card(filled: 7) - padding
    }
    #expect(tall == [280, 200, 280])
  }

  @Test("a key of the person's own with the tools stands between the microphone and More, on both pages")
  func ownWithTools() {
    let cards = rails(left: [.palette, .talk], middle: middle, shortcuts: [.allKeys], right: [.command] + right)
    #expect(cards.tools.map(\.mine) == [.palette, .talk, .command, .more, .arrows, .keyboard])
    #expect(cards.tools.map(\.shortcut) == [.allKeys, .talk, .command, .more, .arrows, .keyboard])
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

  private func rails(
    left: [KeyRowKey],
    middle: [KeyRowKey],
    shortcuts: [KeyRowKey] = [],
    right: [KeyRowKey]
  ) -> RailKeys.Cards {
    RailKeys.cards(KeyRowCards(left: left, middle: middle, right: right, shortcuts: shortcuts))
  }
}
