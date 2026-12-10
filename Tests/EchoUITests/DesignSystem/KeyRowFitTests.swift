import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowFitTests {
  // Every key a row can have: the mode and Keyboard keys come with touch and typing.
  private let every: Set<KeyRowKey> = [
    .escape, .tab, .control, .option, .command, .shift, .left, .right, .up, .down, .arrows, .mode, .paste, .more,
    .keyboard,
  ]
  // The keys a row has before touch and typing: no mode key and no Keyboard key.
  private let withoutModeOrKeyboard: Set<KeyRowKey> = [
    .escape, .tab, .control, .option, .command, .shift, .left, .right, .up, .down, .arrows, .paste, .more,
  ]
  // The keys More holds after the first page's that didn't fit.
  private let more: [KeyRowKey] =
    (1...12)
    .map(KeyRowKey.function) + [.forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight]
  // The keys as they stand across with the four arrows.
  private let acrossWithFour: [KeyRowKey] = [
    .escape, .tab, .control, .option, .command, .shift, .left, .up, .down, .right, .mode, .paste, .more, .keyboard,
  ]

  // The first page in a window `width` points wide, the row inside the card's inset at each side.
  private func first(_ width: CGFloat, key: CGFloat = KeyRowLayout.key, present: Set<KeyRowKey>? = nil) -> [KeyRowKey] {
    pages(width, key: key, present: present)[0].keys
  }

  private func pages(_ width: CGFloat, key: CGFloat = KeyRowLayout.key, present: Set<KeyRowKey>? = nil)
    -> [KeyRowFit.Page]
  {
    KeyRowFit.pages(width: width - WindowChrome.cardInset * 2, key: key, present: present ?? every, more: more)
  }

  @Test("at 1,373, 1,024 and 744 points every key stands, with four arrows")
  func wide() {
    for width: CGFloat in [1373, 1024, 744] {
      #expect(first(width) == acrossWithFour)
    }
  }

  @Test("at 430 points the row keeps Keyboard, More, Esc, ⌃, ⌘, the pad, Tab and ⌥")
  func at430() {
    #expect(first(430) == [.escape, .tab, .control, .option, .command, .arrows, .more, .keyboard])
  }

  @Test("at 393 and at 375 points it keeps Keyboard, More, Esc, ⌃, ⌘, the pad and Tab")
  func phones() {
    for width: CGFloat in [393, 375] {
      #expect(first(width) == [.escape, .tab, .control, .command, .arrows, .more, .keyboard])
    }
  }

  @Test("at 320 points it keeps Keyboard, More, Esc, ⌃, ⌘ and the pad")
  func at320() {
    #expect(first(320) == [.escape, .control, .command, .arrows, .more, .keyboard])
  }

  @Test("with keys 64 points wide, as at the largest text size, 393 points keep Keyboard, More, Esc, ⌃ and ⌘")
  func largestText() {
    #expect(first(393, key: 64) == [.escape, .control, .command, .more, .keyboard])
  }

  @Test("More always stands")
  func moreStands() {
    for width: CGFloat in [0, 60, 120, 393, 1373] {
      let all = pages(width)
      #expect(all.allSatisfy { $0.keys.contains(.more) })
    }
    let alone = first(60, present: [.escape, .tab])
    #expect(alone.contains(.more))
  }

  @Test("what doesn't fit falls into More's pages in its order, before the F-keys")
  func overflow() {
    let more = pages(393)
      .dropFirst()
      .flatMap(\.leading)
    #expect(Array(more.prefix(5)) == [.option, .shift, .mode, .paste, .function(1)])
    #expect(more == [.option, .shift, .mode, .paste] + self.more)
  }

  @Test("More's pages are as wide as the row, with More and Keyboard at the same place on each")
  func morePages() {
    let all = pages(744)
    let slots = KeyRowFit.slots(width: 744 - WindowChrome.cardInset * 2, key: KeyRowLayout.key)
    #expect(all.count == 3)
    for page in all.dropFirst() {
      #expect(page.keys.count <= slots)
      #expect(page.trailing == [.more, .keyboard])
    }
    #expect(all[0].trailing == [.mode, .paste, .more, .keyboard])
  }

  @Test("a key is never narrower than the touch minimum")
  func touchMinimum() {
    #expect(KeyRowFit.key(30) == KeyRowLayout.key)
    #expect(KeyRowFit.key(90) == KeyRowLayout.keyMost)
    #expect(first(393, key: 30) == first(393))
  }

  @Test("the order across never changes, only what stays")
  func order() {
    let across: [KeyRowKey] = [
      .escape, .tab, .control, .option, .command, .shift, .arrows, .mode, .paste, .more, .keyboard,
    ]
    for width: CGFloat in stride(from: 320, through: 1373, by: 7) {
      let kept = first(width)
        .map { KeyRowFit.fourArrows.contains($0) ? .arrows : $0 }
      let unique = kept.enumerated()
        .filter { $0.offset == 0 || kept[$0.offset - 1] != $0.element }
        .map(\.element)
      #expect(unique == across.filter(unique.contains))
    }
  }

  @Test("a row without the mode and Keyboard keys fits the keys it has")
  func withoutTouchAndTyping() {
    #expect(first(393, present: withoutModeOrKeyboard) == [.escape, .tab, .control, .option, .command, .arrows, .more])
    #expect(
      first(744, present: withoutModeOrKeyboard) == [
        .escape, .tab, .control, .option, .command, .shift, .left, .up, .down, .right, .paste, .more,
      ]
    )
  }

  @Test("the row is a key's height and its padding")
  func height() {
    #expect(KeyRowFit.height(key: KeyRowLayout.key) == 52)
    #expect(KeyRowFit.height(key: 100) == 72)
  }
}
