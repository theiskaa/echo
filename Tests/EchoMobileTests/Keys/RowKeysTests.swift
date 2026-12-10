import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct RowKeysTests {
  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  // A tap on a key of the row: its down at `time`, its up a tenth of a second later.
  private func tap(_ row: inout RowKeys, _ key: KeyRowKey, at time: Duration = .zero, held: Modifiers = []) -> [Key] {
    row.press(key, at: time, held: held) + row.lift(key, at: time + .milliseconds(100), held: held)
  }

  @Test("Esc, Tab, the arrows and the F-keys send their Mac codes with the latched modifiers")
  func codes() throws {
    var row = RowKeys()
    _ = tap(&row, .command)
    _ = tap(&row, .command, at: .milliseconds(300))
    let expected: [(KeyRowKey, UInt16)] = [
      (.escape, 53), (.tab, 48), (.left, 123), (.right, 124), (.down, 125), (.up, 126), (.function(1), 122),
      (.function(12), 111), (.forwardDelete, 117), (.home, 115), (.end, 119), (.pageUp, 116), (.pageDown, 121),
    ]
    for (rowKey, code) in expected {
      #expect(try tap(&row, rowKey) == [key(code, true, .command), key(code, false, .command)])
    }
    let both: Modifiers = [.command, .shift]
    #expect(try tap(&row, .escape, held: .shift) == [key(53, true, both), key(53, false, both)])
  }

  @Test("a key goes down on touch and up on lift")
  func downAndUp() throws {
    var row = RowKeys()
    #expect(try row.press(.down, at: .zero, held: []) == [key(125, true)])
    #expect(row.press(.down, at: .zero, held: []).isEmpty)
    #expect(try row.lift(.down, at: .seconds(2), held: []) == [key(125, false)])
    #expect(row.lift(.down, at: .seconds(2), held: []).isEmpty)
  }

  @Test("a press that is cancelled sends its up and stops repeating")
  func cancelled() throws {
    var row = RowKeys()
    var repeats = KeyRepeat()
    for sent in row.press(.down, at: .zero, held: []) {
      repeats.note(sent, at: .zero)
    }
    #expect(try repeats.fire(at: .seconds(1)) == key(125, true))
    let up = row.lift(.down, at: .seconds(1), held: [])
    #expect(try up == [key(125, false)])
    for sent in up {
      repeats.note(sent, at: .seconds(1))
    }
    #expect(repeats.fire(at: .seconds(5)) == nil)
  }

  @Test("a once is used up at the next row key's up, not its down")
  func onceAtTheUp() throws {
    var row = RowKeys()
    #expect(try tap(&row, .command) == [key(55, true, .command)])
    #expect(try row.press(.left, at: .seconds(1), held: []) == [key(123, true, .command)])
    #expect(row.modifiers == .command)
    #expect(try row.lift(.left, at: .seconds(2), held: []) == [key(123, false, .command), key(55, false)])
    #expect(row.modifiers.isEmpty)
    #expect(row.shown[.command] == .off)
  }

  @Test("a row modifier's up never carries itself")
  func upWithoutItself() throws {
    var row = RowKeys()
    _ = tap(&row, .shift)
    _ = tap(&row, .command)
    #expect(row.modifiers == [.command, .shift])
    #expect(try row.use(held: []) == [key(55, false, .shift), key(56, false)])
    _ = tap(&row, .option, at: .seconds(1))
    #expect(try tap(&row, .option, at: .seconds(3)) == [key(58, false)])
  }

  @Test("holding a modifier sends its down at the touch and its up at the lift")
  func holding() throws {
    var row = RowKeys()
    #expect(try row.press(.option, at: .zero, held: []) == [key(58, true, .option)])
    #expect(row.shown[.option] == .held)
    #expect(try row.press(.escape, at: .milliseconds(100), held: []) == [key(53, true, .option)])
    _ = row.lift(.escape, at: .milliseconds(150), held: [])
    #expect(try row.lift(.option, at: .milliseconds(200), held: []) == [key(58, false)])
    #expect(row.shown[.option] == .off)
  }

  @Test("hiding the row lets up every row key still down")
  func hiding() throws {
    var row = RowKeys()
    _ = tap(&row, .control)
    _ = row.press(.pageDown, at: .zero, held: [])
    _ = row.press(.shift, at: .zero, held: [])
    let ups = row.hidden(held: [])
    #expect(try ups == [key(121, false, [.control, .shift]), key(56, false, .control), key(59, false)])
    #expect(row.modifiers.isEmpty)
    #expect(row.lift(.pageDown, at: .seconds(1), held: []).isEmpty)
  }

  @Test("turning the page lets up the keys still down and keeps the latches")
  func paging() throws {
    var row = RowKeys()
    _ = tap(&row, .command)
    _ = row.press(.tab, at: .zero, held: [])
    #expect(try row.paged(held: []) == [key(48, false, .command)])
    #expect(row.shown[.command] == .once)
    #expect(try tap(&row, .function(5)) == [key(96, true, .command), key(96, false, .command), key(55, false)])
  }

  @Test("Paste sends ⌘V with the latched modifiers, and V's up with them alone")
  func paste() throws {
    var row = RowKeys()
    _ = tap(&row, .option)
    _ = tap(&row, .shift)
    let pasted = row.paste(held: [])
    let paste = try #require(pasted)
    #expect(paste.before.isEmpty)
    #expect(try paste.down == key(KeyCode.v, true, [.command, .option, .shift]))
    #expect(try paste.up == key(KeyCode.v, false, [.option, .shift]))
    #expect(try row.use(held: []) == [key(58, false, .shift), key(56, false)])
  }

  @Test("Switch Apps holds ⌘ while Tab is tapped again, and the next other input lets ⌘ go first")
  func switchApps() throws {
    var row = RowKeys()
    #expect(
      try tap(&row, .switchApps) == [key(55, true, .command), key(48, true, .command), key(48, false, .command)]
    )
    #expect(row.shown[.command] == .locked)
    #expect(try tap(&row, .switchApps) == [key(48, true, .command), key(48, false, .command)])
    #expect(try row.press(.escape, at: .seconds(1), held: []) == [key(55, false), key(53, true)])
    #expect(row.shown[.command] == .off)
  }

  @Test("a tap on ⌘ while switching apps lets ⌘ go and does nothing more")
  func commandEndsSwitching() throws {
    var row = RowKeys()
    _ = tap(&row, .switchApps)
    #expect(try tap(&row, .command, at: .seconds(1)) == [key(55, false)])
    #expect(row.shown[.command] == .off)
  }

  @Test("Switch Apps with ⇧ latched steps back")
  func stepsBack() throws {
    var row = RowKeys()
    _ = tap(&row, .shift)
    _ = tap(&row, .shift, at: .milliseconds(300))
    #expect(
      try tap(&row, .switchApps, at: .seconds(1)) == [
        key(55, true, [.command, .shift]), key(48, true, [.command, .shift]), key(48, false, [.command, .shift]),
      ]
    )
    #expect(row.shown[.shift] == .locked)
  }

  @Test("Spotlight sends ⌘ Space and leaves the other latches")
  func spotlight() throws {
    var row = RowKeys()
    _ = tap(&row, .option)
    #expect(
      try tap(&row, .spotlight, at: .seconds(1)) == [
        key(55, true, .command), key(49, true, .command), key(49, false, .command), key(55, false, .option),
      ]
    )
    #expect(row.shown[.option] == .once)
  }

  @Test("the arrow pad presses the arrow it slides toward, and lets it up at the lift")
  func pad() throws {
    var row = RowKeys()
    #expect(row.press(.arrows, at: .zero, held: []).isEmpty)
    #expect(try row.slide(CGSize(width: 0, height: -12), held: []) == [key(126, true)])
    #expect(try row.slide(CGSize(width: 14, height: 0), held: []) == [key(126, false), key(124, true)])
    #expect(try row.lift(.arrows, at: .seconds(1), held: []) == [key(124, false)])
  }

  @Test("VoiceOver's press of a key sends its down and up together, and steps a modifier")
  func activation() throws {
    var row = RowKeys()
    #expect(try row.activate(.tab, held: []) == [key(48, true), key(48, false)])
    #expect(try row.activate(.control, held: []) == [key(59, true, .control)])
    #expect(row.activate(.control, held: []).isEmpty)
    #expect(row.shown[.control] == .locked)
    #expect(try row.activate(.control, held: []) == [key(59, false)])
  }

  @Test("a let go clears every latch and Switch Apps")
  func letGo() {
    var row = RowKeys()
    _ = tap(&row, .control)
    _ = tap(&row, .switchApps)
    row.letGo()
    #expect(row.modifiers.isEmpty)
    #expect(row.shown.values.allSatisfy { $0 == .off })
    #expect(!row.isSwitching)
  }
}
