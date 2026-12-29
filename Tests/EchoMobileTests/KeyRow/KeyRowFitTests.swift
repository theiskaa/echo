import CoreGraphics
import EchoFront
import Testing

@testable import EchoUI

/// The keys row Echo ships, laid out at the widths it meets: the standard row's cards as the person has them until
/// they change them (``KeyRowCapPresenter/cards(_:hardwareKeyboard:)``).
struct KeyRowFitTests {
  // The standard row's cards, with the Keyboard key or, with a hardware keyboard, without it.
  private func cards(hardware: Bool) -> KeyRowCards {
    KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: hardware)
  }

  private func layout(_ width: CGFloat, hardware: Bool, key: CGFloat = KeyRowLayout.key) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, cards: cards(hardware: hardware))
  }

  @Test(
    "the standard row is Actions, Talk, seven keys, More, the arrows and the Keyboard key, with seven favorites and All Keys"
  )
  func standardCards() {
    let shipped = cards(hardware: false)
    #expect(shipped.left == [.palette, .talk])
    #expect(shipped.middle == [.escape, .tab, .control, .option, .command, .shift, .paste])
    #expect(shipped.right == [.more, .arrows, .keyboard])
    #expect(shipped.shortcuts.count == 8)
    #expect(shipped.shortcuts.last == .allKeys)
    #expect(cards(hardware: true).right == [.more, .arrows])
  }

  @Test(
    "without a hardware keyboard the standard row scrolls up to 433 points and fits from 434",
    arguments: [(359, true), (433, true), (434, false), (728, false)]
  )
  func boundaryWithoutHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: false).scrolls == scrolls)
  }

  @Test(
    "with a hardware keyboard the standard row scrolls up to 414 points and fits from 415",
    arguments: [(341, true), (414, true), (415, false), (424, false)]
  )
  func boundaryWithHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: true).scrolls == scrolls)
  }

  @Test("the least width the standard row fits is thirteen of the narrowest cells and its three cards")
  func leastWidth() {
    let least = CGFloat(13) * KeyRowLayout.cellLeast + KeyRowLayout.padding * 6 + KeyRowLayout.cardGap * 2
    #expect(least == 433.5)
    let row = layout(least, hardware: false)
    #expect(row.span(in: least) == least)
  }

  @Test("the middle takes room for its longer page, the eight shortcut keys, and More stands fixed at its end")
  func slots() {
    for hardware in [false, true] {
      let row = layout(1000, hardware: hardware)
      #expect(row.slots == 8)
      #expect(row.fixed == [.more])
      #expect(row.page(swapped: false) == cards(hardware: hardware).middle)
      #expect(row.page(swapped: true) == cards(hardware: hardware).shortcuts)
    }
  }

  @Test(
    "where it scrolls All Keys is pinned at the shortcut page's end and the favorites before it scroll",
    arguments: [(386, false), (430, false), (341, true), (408, true)]
  )
  func pinned(width: Int, hardware: Bool) {
    let row = layout(CGFloat(width), hardware: hardware)
    let shortcuts = cards(hardware: hardware).shortcuts
    #expect(row.scrolls)
    #expect(row.pinnedShortcuts == [.allKeys])
    #expect(row.scrollingShortcuts == Array(shortcuts.dropLast()))
    #expect(row.shortcutsRoom.whole == row.whole - 1)
  }

  @Test("where it fits every key of both pages shows and nothing is pinned")
  func nothingPinnedWhereItFits() {
    for (width, hardware) in [(CGFloat(434), false), (464, false), (415, true), (820, false)] {
      let row = layout(width, hardware: hardware)
      #expect(!row.scrolls)
      #expect(row.pinnedShortcuts.isEmpty)
    }
  }

  @Test(
    "where it scrolls the middle shows as many whole keys as the width leaves",
    arguments: [(401, false, 6), (402, false, 7), (433, false, 7), (382, true, 6), (383, true, 7), (414, true, 7)]
  )
  func shownAtWidth(width: Int, hardware: Bool, whole: Int) {
    #expect(layout(CGFloat(width), hardware: hardware).whole == whole)
  }

  @Test("Actions and the microphone stand on a card as wide as the arrows' and the Keyboard key's, at every width")
  func sideCardsAlike() {
    for width in stride(from: CGFloat(320), through: 820, by: 1) {
      let row = layout(width, hardware: false)
      #expect(row.left.count != 2 || row.leftCell == row.toolCell)
    }
  }

  @Test("the last key of a page stands as far from More as the keys of the page stand from each other")
  func evenUpToMore() {
    for width: CGFloat in [402, 434, 450, 820] {
      let row = layout(width, hardware: false)
      let pitch = row.pageCell(swapped: false)
      let room = CGFloat(row.scrolls ? row.whole : row.slots) * row.cell
      let last = row.pageShift(swapped: false) + pitch * (CGFloat(row.middle.count) - 0.5)
      #expect(abs(room + row.cell / 2 - last - pitch) < 0.001)
    }
  }

  @Test("where every key fits the seven keys spread over the eight cells' room, so no gap stands before More")
  func noGapBeforeMore() {
    let row = layout(820, hardware: false)
    #expect(row.pageCell(swapped: false) * 7 == row.cell * 8)
    #expect(row.pageCell(swapped: true) == row.cell)
  }

  @Test(
    "a scrolling row's page with fewer keys than its room spreads them over it, and one that scrolls keeps the cell"
  )
  func noGapWhereItScrolls() {
    let layout = { (middle: [KeyRowKey], more: [KeyRowKey]) in
      let row = KeyRowArrangement(left: [.palette], middle: middle, more: more, arrows: true)
      let cards = KeyRowCapPresenter.cards(KeyRowChoice(arrangement: row), hardwareKeyboard: false)
      return KeyRowFit.layout(width: 374, key: KeyRowLayout.key, cards: cards)
    }
    let mine = layout([.escape, .tab, .command, .paste, .control], KeyRowCatalog.standard.more)
    #expect(mine.scrolls && mine.whole == 6)
    #expect(mine.pageCell(swapped: false) * 5 == mine.cell * 6)
    #expect(mine.pageCell(swapped: true) == mine.cell)
    #expect(!mine.showsShortcuts)
    let favorites = layout(KeyRowCatalog.standard.middle, [.home, .end, .pageUp, .pageDown])
    #expect(favorites.scrolls && favorites.whole == 6 && favorites.showsShortcuts)
    #expect(favorites.pageCell(swapped: true) * 5 == favorites.cell * 6)
  }

  @Test("a middle of few keys spreads them no further than half again a cell, so they stay one group")
  func fewKeysStayTogether() {
    let few = KeyRowArrangement(
      left: [.palette],
      middle: [.escape, .tab],
      more: [.home, .end, .pageUp],
      arrows: true
    )
    let cards = KeyRowCapPresenter.cards(KeyRowChoice(arrangement: few), hardwareKeyboard: false)
    let row = KeyRowFit.layout(width: 820, key: KeyRowLayout.key, cards: cards)
    #expect(row.slots == 4)
    #expect(row.pageCell(swapped: false) == row.cell * KeyRowLayout.spreadMost)
  }

  // The standard row laid out where it may take two lines or not.
  private func phone(_ width: CGFloat, key: CGFloat = KeyRowLayout.key, stacks: Bool = false) -> KeyRowFit.Layout {
    KeyRowFit.layout(width: width, key: key, cards: cards(hardware: false), stacks: stacks)
  }

  @Test(
    "beside Actions and the microphone every modifier shows whole on an upright iPhone, and all but ⇧ on the narrowest",
    arguments: [(359, 5), (374, 6), (386, 6), (424, 7)]
  )
  func iPhoneActions(width: Int, whole: Int) {
    let row = phone(CGFloat(width))
    #expect(row.left == [.palette, .talk])
    #expect(row.right == [.arrows, .keyboard])
    #expect(row.whole == whole)
    #expect(row.cell >= KeyRowLayout.cellLeast)
  }

  @Test(
    "at the largest text the keys take a line of their own over Actions and the tools, every modifier on it",
    arguments: [359, 374, 386, 424]
  )
  func ownLine(width: Int) {
    let row = phone(CGFloat(width), key: KeyRowLayout.keyMost, stacks: true)
    #expect(row.stacked)
    #expect(row.left == [.palette, .talk])
    #expect(row.right == [.arrows, .keyboard])
    #expect(row.whole >= 6)
    #expect(row.height == KeyRowFit.height(key: KeyRowLayout.keyMost) * 2 + KeyRowLayout.cardGap)
  }

  @Test("the row keeps one line at the default text size, where it may not take two, and where text hides one key")
  func oneLine() {
    #expect(!phone(386, stacks: true).stacked)
    #expect(!phone(386, key: KeyRowLayout.keyMost).stacked)
    #expect(!phone(386, key: 47, stacks: true).stacked)
    #expect(phone(386, key: 47, stacks: true).height == KeyRowFit.height(key: 47))
    #expect(!layout(820, hardware: false, key: KeyRowLayout.keyMost).stacked)
  }
}
