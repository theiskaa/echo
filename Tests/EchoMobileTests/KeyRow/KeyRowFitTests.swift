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
    #expect(shipped.middle == [.escape, .tab, .control, .option, .command, .shift, .paste])
    #expect(shipped.right == [.more, .arrows, .keyboard])
    #expect(shipped.shortcuts.count == 8)
    #expect(shipped.shortcuts.last == .allKeys)
    #expect(cards(hardware: true).right == [.more, .arrows])
  }

  @Test(
    "without a hardware keyboard the standard row scrolls up to 376 points and fits from 377",
    arguments: [(359, true), (376, true), (377, false), (386, false), (424, false)]
  )
  func boundaryWithoutHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: false).scrolls == scrolls)
  }

  @Test(
    "with a hardware keyboard the standard row scrolls up to 354 points and fits from 355",
    arguments: [(341, true), (354, true), (355, false), (373, false)]
  )
  func boundaryWithHardware(width: Int, scrolls: Bool) {
    #expect(layout(CGFloat(width), hardware: true).scrolls == scrolls)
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
    arguments: [(359, false), (376, false), (341, true), (354, true)]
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
    for (width, hardware) in [(CGFloat(377), false), (424, false), (355, true), (820, false)] {
      let row = layout(width, hardware: hardware)
      #expect(!row.scrolls)
      #expect(row.pinnedShortcuts.isEmpty)
    }
  }

  @Test(
    "where it scrolls the middle shows as many whole keys as the width leaves",
    arguments: [(343, false, 6), (344, false, 7), (376, false, 7), (321, true, 6), (322, true, 7), (354, true, 7)]
  )
  func shownAtWidth(width: Int, hardware: Bool, whole: Int) {
    #expect(layout(CGFloat(width), hardware: hardware).whole == whole)
  }

  // An iPhone's cards, Actions alone on the left, laid out where the row may take two lines or not.
  private func phone(_ width: CGFloat, key: CGFloat = KeyRowLayout.key, stacks: Bool = false) -> KeyRowFit.Layout {
    let cards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false, here: .iPhone)
    return KeyRowFit.layout(width: width, key: key, cards: cards, stacks: stacks)
  }

  @Test(
    "beside Actions every modifier shows whole on an upright iPhone, and all but ⇧ on the narrowest",
    arguments: [(359, 5), (374, 6), (386, 6), (424, 7)]
  )
  func iPhoneActions(width: Int, whole: Int) {
    let row = phone(CGFloat(width))
    #expect(row.left == [.palette])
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
    #expect(row.left == [.palette])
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
