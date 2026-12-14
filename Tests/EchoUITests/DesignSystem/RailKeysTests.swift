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

  @Test("every key of the row's left card and middle and More stands in the keys' card, two to a line, in order")
  func keysCard() {
    let cards = RailKeys.cards(left: left, middle: middle, right: right, side: .leading)
    #expect(mine(cards) == [[.escape, .tab], [.control, .option], [.shift, .command], [.paste, .more]])
  }

  @Test("each cell holds the shortcut key More swaps into it, the left card's keys and More the same on both pages")
  func swapCells() {
    let shortcuts: [KeyRowKey] = [.macCommand(.undo), .macCommand(.copy), .allKeys]
    let cards = RailKeys.cards(left: left, middle: [.tab, .shift], shortcuts: shortcuts, right: right, side: .leading)
    #expect(mine(cards) == [[.escape, .tab], [.shift, nil], [.more]])
    #expect(self.shortcuts(cards) == [[.escape, .macCommand(.undo)], [.macCommand(.copy), .allKeys], [.more]])
  }

  @Test("an odd count leaves the last key alone on its line")
  func odd() {
    let cards = RailKeys.cards(left: [], middle: [.tab, .control, .option], right: [.more, .keyboard], side: .leading)
    #expect(mine(cards) == [[.tab, .control], [.option, .more]])
    let alone = RailKeys.cards(left: [], middle: [.tab, .control, .option], right: [.keyboard], side: .leading)
    #expect(mine(alone) == [[.tab, .control], [.option]])
  }

  @Test("with the rail on the left the keyboard's key stands at the screen's edge and the joystick toward the picture")
  func toolsLeft() {
    #expect(RailKeys.cards(left: left, middle: middle, right: right, side: .leading).tools == [.keyboard, .arrows])
  }

  @Test("with the rail on the right the tools swap columns, the keyboard's key again at the edge")
  func toolsRight() {
    #expect(RailKeys.cards(left: left, middle: middle, right: right, side: .trailing).tools == [.arrows, .keyboard])
  }

  @Test("with the joystick hidden the tools' card holds the keyboard's key alone")
  func noJoystick() {
    let cards = RailKeys.cards(left: [], middle: middle, right: [.more, .keyboard], side: .leading)
    #expect(cards.tools == [.keyboard])
  }
}
