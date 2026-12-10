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
  // The keys a row has with touch but before typing: the mode key, and no Keyboard key.
  private let withoutKeyboard: Set<KeyRowKey> = [
    .escape, .tab, .control, .option, .command, .shift, .left, .right, .up, .down, .arrows, .mode, .paste, .more,
  ]
  private let functions = (1...12)
    .map(KeyRowKey.function)
  private let moving: [KeyRowKey] = [.forwardDelete, .home, .end, .pageUp, .pageDown]
  private let system: [KeyRowKey] = [.switchApps, .spotlight]
  // The Mac's system actions, which follow Switch Apps and Spotlight in the tray.
  private let actions: [KeyRowKey] = [.missionControl, .appWindows, .showDesktop, .apps, .notificationCenter]

  // The row in a window `width` points wide, inside the card's inset at each side.
  private func layout(
    _ width: CGFloat,
    key: CGFloat = KeyRowLayout.key,
    present: Set<KeyRowKey>? = nil,
    more: [KeyRowKey]? = nil
  ) -> KeyRowFit.Layout {
    KeyRowFit.layout(
      width: width - WindowChrome.cardInset * 2,
      key: key,
      present: present ?? every,
      more: more ?? functions + moving + system
    )
  }

  @Test("a window 320, 375, 393, 402, 430, 744 and 1,024 points wide holds 6, 8, 8, 8, 9, 16 and 22 cells")
  func slots() {
    let widths: [CGFloat] = [320, 375, 393, 402, 430, 744, 1024]
    let slots = widths.map { KeyRowFit.slots(width: $0 - WindowChrome.cardInset * 2, key: KeyRowLayout.key) }
    #expect(slots == [6, 8, 8, 8, 9, 16, 22])
  }

  @Test("at 744 and 1,024 points every key stands with four arrows, the two groups apart")
  func wide() {
    for width: CGFloat in [744, 1024] {
      let row = layout(width)
      #expect(row.leading == [[.escape, .tab], [.control, .option, .command, .shift]])
      #expect(row.trailing == [.paste, .mode, .more, .left, .up, .down, .right, .keyboard])
      #expect(row.apart)
    }
  }

  @Test("at 430 points the row keeps every modifier and Tab, on one glass, the pad for the arrows")
  func at430() {
    let row = layout(430)
    #expect(row.leading == [[.escape, .tab], [.control, .option, .command, .shift]])
    #expect(row.trailing == [.more, .arrows, .keyboard])
    #expect(!row.apart)
  }

  @Test("at 402, 393 and 375 points it keeps Esc and every modifier, Tab going to the tray")
  func phones() {
    for width: CGFloat in [402, 393, 375] {
      let row = layout(width)
      #expect(row.leading == [[.escape], [.control, .option, .command, .shift]])
      #expect(row.trailing == [.more, .arrows, .keyboard])
      #expect(row.tray.first == [[.tab, .mode]])
    }
  }

  @Test("at 320 points it keeps Keyboard, More, Esc, ⌃, ⌘ and the pad, ⇧ and ⌥ next in the tray")
  func at320() {
    let row = layout(320)
    #expect(row.keys == [.escape, .control, .command, .more, .arrows, .keyboard])
    #expect(row.tray.first == [[.tab, .option, .shift, .mode]])
  }

  @Test("before touch and typing, a phone's row keeps every modifier and Tab, and Paste heads the tray's editing keys")
  func withoutModeKeys() {
    let row = layout(393, present: withoutModeOrKeyboard)
    #expect(row.leading == [[.escape, .tab], [.control, .option, .command, .shift]])
    #expect(row.trailing == [.more, .arrows])
    #expect(row.tray.last == [[.paste] + moving, system])
  }

  @Test("with keys 64 points wide, as at the largest text size, 393 points keep Keyboard, More, Esc, ⌃ and ⌘")
  func largestText() {
    #expect(layout(393, key: 64).keys == [.escape, .control, .command, .more, .keyboard])
  }

  @Test("More always stands, however narrow the row")
  func moreStands() {
    let row = KeyRowFit.layout(width: 10, key: KeyRowLayout.key, present: every, more: [])
    #expect(row.keys.contains(.more))
  }

  @Test("the tray holds what went, then the F-keys, then Paste and ⌦ to Page Down, then the system's keys")
  func trayOrder() {
    let row = layout(320, present: withoutModeOrKeyboard)
    #expect(row.trayKeys == [.tab, .option] + functions + [.paste] + moving + system)
  }

  @Test("a group shares the line before when it fits there whole, and starts its own when it doesn't")
  func trayLines() {
    let phone = layout(393, present: withoutModeOrKeyboard)
    #expect(
      phone.tray == [
        [Array(functions[0..<8])], [Array(functions[8..<12])], [[.paste] + moving, system],
      ]
    )
    #expect(layout(744).tray == [[functions], [moving, system]])
    #expect(layout(1024).tray == [[functions, moving, system]])
  }

  @Test("a key never stands alone on a line where it fits on another")
  func noLoneKey() {
    let row = layout(430)
    #expect(
      row.tray == [
        [[.mode], Array(functions[0..<8])], [Array(functions[8..<12])], [[.paste] + moving, system],
      ]
    )
    for width: CGFloat in [320, 375, 393, 402, 430, 744, 1024] {
      for present in [every, withoutModeOrKeyboard, withoutKeyboard] {
        for more in [functions + moving + system, functions + moving + system + actions] {
          let lines = layout(width, present: present, more: more).tray
          #expect(lines.allSatisfy { $0.joined().count > 1 })
        }
      }
    }
  }

  @Test("a key alone on a line takes the next group's first keys beside it, the F-keys still in fours")
  func loneKeyTakesTheNextGroup() {
    let row = layout(393, present: withoutKeyboard)
    #expect(row.keys == [.escape, .tab, .control, .option, .command, .shift, .more, .arrows])
    #expect(
      row.tray == [
        [[.mode], Array(functions[0..<4])], [Array(functions[4..<12])], [[.paste] + moving, system],
      ]
    )
  }

  @Test("a group's last line takes a key from the line before rather than hold one alone")
  func lastLineTakesAKey() {
    let row = layout(320, more: functions + moving + system + actions)
    let tail = Array(row.tray.suffix(2))
    #expect(tail == [[system + actions.prefix(3)], [Array(actions.suffix(2))]])
    #expect(row.trayKeys == [.tab, .option, .shift, .mode] + functions + [.paste] + moving + system + actions)
  }

  @Test("F-keys break only between fours")
  func functionFours() {
    let lines = layout(320).tray
      .map { $0.flatMap(\.self) }
      .filter { $0.contains(.function(1)) || $0.contains(.function(5)) || $0.contains(.function(9)) }
    #expect(lines == [Array(functions[0..<4]), Array(functions[4..<8]), Array(functions[8..<12])])
  }

  @Test("a key grows with the text up to the most a key takes, and never under the touch minimum")
  func keyWidths() {
    #expect(KeyRowFit.key(30) == KeyRowLayout.key)
    #expect(KeyRowFit.key(50) == 50)
    #expect(KeyRowFit.key(90) == KeyRowLayout.keyMost)
    #expect(KeyRowFit.height(key: KeyRowLayout.key) == KeyRowLayout.key + KeyRowLayout.padding * 2)
  }
}
