import EchoWire
import Testing

@testable import EchoMobile

struct KeyRepeatTests {
  private let a: UInt16 = 0
  private let b: UInt16 = 11
  // The key left of 1, whose ⌃⌘ is the iPad's control shortcut.
  private let grave: UInt16 = 50

  private func key(_ code: UInt16, down: Bool = true, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  @Test("a held key repeats after half a second, then every 83 ms, as a Mac's keyboard does by default")
  func repeatsAtTheRate() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero, isShortcut: false)
    #expect(repeats.next == .milliseconds(500))
    #expect(repeats.fire(at: .milliseconds(499)) == nil)
    #expect(repeats.fire(at: .milliseconds(500)) == (try key(a)))
    #expect(repeats.next == .nanoseconds(583_333_333))
    #expect(repeats.fire(at: .milliseconds(583)) == nil)
    #expect(repeats.fire(at: .nanoseconds(583_333_333)) == (try key(a)))
    #expect(repeats.next == .nanoseconds(666_666_666))
  }

  @Test("a new key stops the old one repeating, and letting go of the old one leaves the new one repeating")
  func newestRepeats() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero, isShortcut: false)
    repeats.note(try key(b), at: .milliseconds(300), isShortcut: false)
    repeats.note(try key(a, down: false), at: .milliseconds(400), isShortcut: false)
    #expect(repeats.fire(at: .milliseconds(500)) == nil)
    #expect(repeats.fire(at: .milliseconds(800)) == (try key(b)))
  }

  @Test("its key up stops it, and so does a let go, which losing key makes too")
  func upAndLetGoStop() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero, isShortcut: false)
    repeats.note(try key(a, down: false), at: .milliseconds(100), isShortcut: false)
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(1)) == nil)
    repeats.note(try key(a), at: .seconds(2), isShortcut: false)
    _ = repeats.fire(at: .milliseconds(2_500))
    repeats.stop()
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(3)) == nil)
  }

  @Test("modifiers, Caps Lock and the control shortcut never repeat, and the shortcut stops the key before it")
  func neverRepeat() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(ModifierKeys.leftShift, .shift), at: .zero, isShortcut: false)
    repeats.note(try key(ModifierKeys.capsLock, .capsLock), at: .zero, isShortcut: false)
    #expect(repeats.next == nil)
    repeats.note(try key(a), at: .zero, isShortcut: false)
    repeats.note(try key(grave, [.control, .command]), at: .milliseconds(100), isShortcut: true)
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(1)) == nil)
  }

  @Test("a modifier pressed while a key repeats doesn't stop it, and the repeats go with it held")
  func modifierJoins() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero, isShortcut: false)
    repeats.note(try key(ModifierKeys.leftShift, .shift), at: .milliseconds(200), isShortcut: false)
    #expect(repeats.fire(at: .milliseconds(500)) == (try key(a, .shift)))
    repeats.note(try key(ModifierKeys.leftShift, down: false), at: .milliseconds(550), isShortcut: false)
    #expect(repeats.fire(at: .milliseconds(600)) == (try key(a)))
  }

  @Test("repeats missed while the iPad was busy are skipped, not sent all at once")
  func missedSkipped() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero, isShortcut: false)
    #expect(repeats.fire(at: .seconds(1)) == (try key(a)))
    #expect(repeats.fire(at: .seconds(1)) == nil)
    #expect(repeats.next == .nanoseconds(1_083_333_331))
  }
}
