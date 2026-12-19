import EchoFront
import EchoModel
import EchoWire
import Testing

struct KeyRepeatTests {
  private let a: UInt16 = 0
  private let b: UInt16 = 11

  private func key(_ code: UInt16, down: Bool = true, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  @Test("typing, deleting and moving repeat when held, with ⇧ and ⌥ too, but a command with ⌘ or ⌃ never does")
  func commandsDontRepeat() throws {
    #expect(KeyRepeat.repeats(try key(a), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(a, [.shift, .option]), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.delete, .option), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.right, .shift), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.right, [.shift, .command]), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.pageDown, .control), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(13, .command), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(KeyCode.q, .command), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(KeyCode.delete, .command), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(KeyCode.d, .control), from: .macKeyboard))
  }

  @Test("until the shared Mac says its pace, a held key repeats after half a second, then every 83 ms, as macOS does")
  func repeatsAtTheStandardPace() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    #expect(repeats.next == .milliseconds(500))
    #expect(repeats.fire(at: .milliseconds(499)) == nil)
    #expect(repeats.fire(at: .milliseconds(500)) == (try key(a)))
    #expect(repeats.next == .microseconds(583_333))
    #expect(repeats.fire(at: .milliseconds(583)) == nil)
    #expect(repeats.fire(at: .microseconds(583_333)) == (try key(a)))
    #expect(repeats.next == .microseconds(666_666))
  }

  @Test("a held key repeats after the shared Mac's delay, then at its rate")
  func sharedMacsPace() throws {
    var repeating = KeyRepeat()
    repeating.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let down = try key(a)
    repeating.note(down, at: .zero)
    #expect(repeating.next == .milliseconds(225))
    #expect(repeating.fire(at: .milliseconds(225)) == down)
    #expect(repeating.next == .milliseconds(255))
  }

  @Test("no key repeats while the shared Mac's repeat is off, and turning it off stops the one repeating")
  func off() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    repeating.pace = .off
    #expect(repeating.next == nil)
    #expect(repeating.fire(at: .seconds(1)) == nil)
    repeating.note(try key(b), at: .seconds(2))
    #expect(repeating.next == nil)
    #expect(repeating.fire(at: .seconds(3)) == nil)
  }

  @Test("a new pace heard mid-hold times the next repeat again: from the key's down, then from its last repeat")
  func newPaceMidHold() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    repeating.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    #expect(repeating.next == .milliseconds(225))
    #expect(repeating.fire(at: .milliseconds(225)) == (try key(a)))
    #expect(repeating.next == .milliseconds(255))
    repeating.pace = .standard
    #expect(repeating.next == .microseconds(308_333))
  }

  @Test("a key held while the shared Mac's repeat was off repeats once it is turned on, timed from its down")
  func offThenOn() throws {
    var repeating = KeyRepeat()
    repeating.pace = .off
    repeating.note(try key(a), at: .zero)
    #expect(repeating.next == nil)
    repeating.pace = .standard
    #expect(repeating.next == .milliseconds(500))
    #expect(repeating.fire(at: .milliseconds(500)) == (try key(a)))
  }

  @Test("however quick a pace the shared Mac says, a key repeats no sooner than macOS's own settings let it")
  func heldToMacOSLimits() throws {
    var repeating = KeyRepeat()
    repeating.pace = try #require(KeyRepeatPace(delayMicroseconds: 1_000, intervalMicroseconds: 1_000))
    repeating.note(try key(a), at: .zero)
    #expect(repeating.next == .milliseconds(225))
    #expect(repeating.fire(at: .milliseconds(225)) == (try key(a)))
    #expect(repeating.next == .milliseconds(255))
  }

  @Test("repeats missed over a very long stall are counted at once", .timeLimit(.minutes(1)))
  func longStallCountedAtOnce() throws {
    var repeating = KeyRepeat()
    repeating.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    repeating.note(try key(a), at: .zero)
    let later = Duration.seconds(100 * 365 * 24 * 60 * 60)
    #expect(repeating.fire(at: later) == (try key(a)))
    let next = try #require(repeating.next)
    #expect(next > later)
    #expect(next <= later + .milliseconds(30))
  }

  @Test("repeats carry the modifiers of their key's own down, Fn only when it did, as a press of that key goes")
  func functionOnlyFromTheKey() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    #expect(repeating.fire(at: .milliseconds(500)) == (try key(a)))
    let arrow: UInt16 = 123
    repeating.note(try key(arrow, .function), at: .seconds(1))
    #expect(repeating.fire(at: .milliseconds(1_500)) == (try key(arrow, .function)))
  }

  @Test("⌘ pressed while a key repeats stops it, so V held then ⌘ never sends repeated ⌘Vs")
  func commandStops() throws {
    var repeating = KeyRepeat()
    let v: UInt16 = 9
    repeating.note(try key(v), at: .zero)
    repeating.note(try key(KeyCode.leftCommand, .command), at: .milliseconds(100))
    #expect(repeating.next == nil)
    #expect(repeating.fire(at: .seconds(1)) == nil)
  }

  @Test("a key held with ⌘ from its down repeats with it, as a shortcut held does on a Mac")
  func heldWithCommand() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(KeyCode.leftCommand, .command), at: .zero)
    repeating.note(try key(6, .command), at: .milliseconds(100))
    #expect(repeating.fire(at: .milliseconds(600)) == (try key(6, .command)))
  }

  @Test("a key coming up that never went, as the control shortcut's, stops it repeating if it was that key")
  func liftedStops() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    repeating.lifted(b)
    #expect(repeating.next != nil)
    repeating.lifted(a)
    #expect(repeating.next == nil)
  }

  @Test("a key that goes once stops the one repeating and doesn't repeat itself")
  func goesOnce() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    repeating.note(try key(b), at: .milliseconds(100), repeats: false)
    #expect(repeating.next == nil)
  }

  @Test("a new key stops the old one repeating, and letting go of the old one leaves the new one repeating")
  func newestRepeats() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    repeats.note(try key(b), at: .milliseconds(300))
    repeats.note(try key(a, down: false), at: .milliseconds(400))
    #expect(repeats.fire(at: .milliseconds(500)) == nil)
    #expect(repeats.fire(at: .milliseconds(800)) == (try key(b)))
  }

  @Test("its key up stops it, and so does a let go, which losing key makes too")
  func upAndLetGoStop() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    repeats.note(try key(a, down: false), at: .milliseconds(100))
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(1)) == nil)
    repeats.note(try key(a), at: .seconds(2))
    _ = repeats.fire(at: .milliseconds(2_500))
    repeats.stop()
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(3)) == nil)
  }

  @Test("modifiers, Caps Lock and Fn never repeat")
  func neverRepeat() throws {
    // Each alone, so none can hide another's repeating.
    for (code, modifier) in [
      (KeyCode.leftShift, Modifiers.shift), (KeyCode.capsLock, .capsLock), (KeyCode.function, .function),
    ] {
      var repeats = KeyRepeat()
      repeats.note(try key(code, modifier), at: .zero)
      #expect(repeats.next == nil)
      #expect(repeats.fire(at: .seconds(1)) == nil)
    }
  }

  @Test("a modifier pressed while a key repeats stops it, as the key with it is another chord")
  func modifierPressStops() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    repeats.note(try key(KeyCode.leftShift, .shift), at: .milliseconds(200))
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .milliseconds(500)) == nil)
  }

  @Test("a modifier let go while a key repeats stops it, so ⇧⌘V held never turns into repeated ⌘V as ⇧ comes up")
  func modifierReleaseStops() throws {
    var repeats = KeyRepeat()
    let v: UInt16 = 9
    repeats.note(try key(KeyCode.leftCommand, .command), at: .zero)
    repeats.note(try key(KeyCode.leftShift, [.command, .shift]), at: .zero)
    repeats.note(try key(v, [.command, .shift]), at: .zero)
    #expect(repeats.fire(at: .milliseconds(500)) == (try key(v, [.command, .shift])))
    repeats.note(try key(KeyCode.leftShift, down: false, .command), at: .milliseconds(550))
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .milliseconds(600)) == nil)
  }

  @Test("repeats missed while the device was busy are skipped, not sent all at once")
  func missedSkipped() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    #expect(repeats.fire(at: .seconds(1)) == (try key(a)))
    #expect(repeats.fire(at: .seconds(1)) == nil)
    #expect(repeats.next == .microseconds(1_083_331))
  }

  @Test("on a Mac keyboard command right, home and delete repeat while held, and control D goes once")
  func macKeyboardTable() throws {
    #expect(KeyRepeat.repeats(try key(KeyCode.right, .command), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.home), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.home, .command), from: .macKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.delete), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(KeyCode.d, .control), from: .macKeyboard))
    #expect(!KeyRepeat.repeats(try key(KeyCode.forwardDelete, .control), from: .macKeyboard))
  }

  @Test("only the arrows, ⌦, Page Up and Page Down repeat, never with ⌘; Esc, Tab, the F-keys, Home and End go once")
  func repeating() throws {
    for key: KeyRowKey in [.left, .right, .up, .down, .forwardDelete, .pageUp, .pageDown] {
      let code = try #require(KeyRowCodes.code(key))
      #expect(KeyRepeat.repeats(try #require(Key(code: code, down: true, modifiers: .shift)), from: .keyRow))
      #expect(!KeyRepeat.repeats(try #require(Key(code: code, down: true, modifiers: .command)), from: .keyRow))
      #expect(key.repeats)
    }
    for key: KeyRowKey in [.escape, .tab, .function(1), .function(12), .home, .end] {
      let code = try #require(KeyRowCodes.code(key))
      #expect(!KeyRepeat.repeats(try #require(Key(code: code, down: true, modifiers: [])), from: .keyRow))
      #expect(!key.repeats)
    }
  }

  @Test("on the row command right, control D and home go once while held, and delete repeats")
  func rowTable() throws {
    #expect(!KeyRepeat.repeats(try key(KeyCode.right, .command), from: .keyRow))
    #expect(!KeyRepeat.repeats(try key(KeyCode.d, .control), from: .keyRow))
    #expect(!KeyRepeat.repeats(try key(KeyCode.d), from: .keyRow))
    #expect(!KeyRepeat.repeats(try key(KeyCode.home), from: .keyRow))
    #expect(KeyRepeat.repeats(try key(KeyCode.delete), from: .keyRow))
    #expect(KeyRepeat.repeats(try key(KeyCode.delete, [.control, .option, .shift]), from: .keyRow))
    #expect(!KeyRepeat.repeats(try key(KeyCode.delete, .command), from: .keyRow))
  }

  @Test("the keys the row repeats are the keys its faces say repeat, each by its code")
  func rowRepeatsMatchFaces() throws {
    let keys: [KeyRowKey] = [
      .escape, .tab, .space, .returnKey, .delete, .left, .right, .up, .down, .forwardDelete, .home, .end, .pageUp,
      .pageDown,
    ]
    let numbers = 1...19
    for rowKey in keys + numbers.map(KeyRowKey.function) {
      let code = try #require(KeyRowCodes.code(rowKey))
      #expect(KeyRepeat.repeats(try key(code), from: .keyRow) == rowKey.repeats)
    }
  }

  @Test("on a hardware keyboard only a key with command goes once: control D, home and delete repeat")
  func deviceKeyboardTable() throws {
    #expect(!KeyRepeat.repeats(try key(KeyCode.right, .command), from: .deviceKeyboard))
    #expect(!KeyRepeat.repeats(try key(13, .command), from: .deviceKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.d, .control), from: .deviceKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.home), from: .deviceKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.delete), from: .deviceKeyboard))
    #expect(KeyRepeat.repeats(try key(KeyCode.right, .shift), from: .deviceKeyboard))
  }
}
