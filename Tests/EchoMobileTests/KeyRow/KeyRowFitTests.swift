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

  @Test("the standard row is seven keys, More, the arrows and the Keyboard key, with seven favorites and All Keys")
  func standardCards() {
    let shipped = cards(hardware: false)
    #expect(shipped.left.isEmpty)
    #expect(shipped.middle == [.escape, .tab, .control, .option, .shift, .command, .paste])
    #expect(shipped.right == [.more, .arrows, .keyboard])
    #expect(shipped.shortcuts.count == 8)
    #expect(shipped.shortcuts.last == .allKeys)
    #expect(cards(hardware: true).right == [.more, .arrows])
  }

  @Test(
    "without a hardware keyboard the standard row scrolls up to 409 points and fits from 410",
    arguments: [(377, true), (386, true), (409, true), (410, false), (424, false)]
  )
  func boundaryWithoutHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: false).scrolls == scrolls)
  }

  @Test(
    "with a hardware keyboard the standard row scrolls up to 381 points and fits from 382",
    arguments: [(373, true), (374, true), (381, true), (382, false)]
  )
  func boundaryWithHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: true).scrolls == scrolls)
  }

  @Test("the least width the standard row fits is eleven cells, the padding of two cards and the gap between them")
  func leastWidth() {
    let least = CGFloat(11) * KeyRowLayout.cell + KeyRowLayout.padding * 4 + KeyRowLayout.cardGap
    #expect(least == 410)
    let row = layout(least, hardware: false)
    #expect(row.span(in: .infinity) == least)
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
    arguments: [(377, false), (386, false), (409, false), (373, true), (381, true)]
  )
  func pinned(width: Int, hardware: Bool) {
    let row = layout(CGFloat(width), hardware: hardware)
    let shortcuts = cards(hardware: hardware).shortcuts
    #expect(row.scrolls)
    #expect(row.pinnedShortcuts == [.allKeys])
    #expect(row.scrollingShortcuts == Array(shortcuts.dropLast()))
    #expect(row.shortcutsRoom.whole <= row.scrollingShortcuts.count)
  }

  @Test("where it fits every key of both pages shows and nothing is pinned")
  func nothingPinnedWhereItFits() {
    for (width, hardware) in [(CGFloat(410), false), (424, false), (382, true), (820, false)] {
      let row = layout(width, hardware: hardware)
      #expect(!row.scrolls)
      #expect(row.pinnedShortcuts.isEmpty)
      #expect(row.cut == .zero)
    }
  }

  @Test(
    "where it scrolls, each page shows as many whole keys as the width leaves, the shortcut page before All Keys",
    arguments: [(377, false, 6, 6), (386, false, 6, 6), (409, false, 7, 7), (373, true, 7, 7), (381, true, 7, 7)]
  )
  func shownAtWidth(width: Int, hardware: Bool, mine: Int, favorites: Int) {
    let row = layout(CGFloat(width), hardware: hardware)
    #expect(row.whole == mine)
    #expect(row.shortcutsRoom.whole == favorites)
  }

  @Test(
    "an iPhone's Actions alone on the left leaves the middle whole keys, none under a cell, down to an SE's 359 points",
    arguments: [(359, 4), (386, 5)]
  )
  func iPhoneActions(width: Int, whole: Int) {
    let phone = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false, here: .iPhone)
    let row = KeyRowFit.layout(width: CGFloat(width), key: KeyRowLayout.key, cards: phone)
    #expect(row.left == [.palette])
    #expect(row.right == [.arrows, .keyboard])
    #expect(row.scrolls)
    #expect(row.whole == whole)
    #expect(row.cell >= KeyRowLayout.cell)
    let largest = KeyRowFit.layout(width: CGFloat(width), key: KeyRowLayout.keyMost, cards: phone)
    #expect(largest.whole >= 2)
    #expect(largest.cell >= KeyRowFit.cell(KeyRowLayout.keyMost))
  }
}
