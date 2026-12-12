import EchoFront
import EchoWire
import Testing

struct KeyRepeatTests {
  private let a: UInt16 = 0
  private let b: UInt16 = 11

  private func key(_ code: UInt16, down: Bool = true, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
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

  @Test("a new pace heard mid-hold applies from the repeat after the one already due")
  func newPaceMidHold() throws {
    var repeating = KeyRepeat()
    repeating.note(try key(a), at: .zero)
    repeating.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    #expect(repeating.next == .milliseconds(500))
    #expect(repeating.fire(at: .milliseconds(500)) == (try key(a)))
    #expect(repeating.next == .milliseconds(530))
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
    var repeats = KeyRepeat()
    repeats.note(try key(KeyCode.leftShift, .shift), at: .zero)
    repeats.note(try key(KeyCode.capsLock, .capsLock), at: .zero)
    repeats.note(try key(KeyCode.function, .function), at: .zero)
    #expect(repeats.next == nil)
    #expect(repeats.fire(at: .seconds(1)) == nil)
  }

  @Test("a modifier pressed while a key repeats doesn't stop it, and the repeats go with it held")
  func modifierJoins() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    repeats.note(try key(KeyCode.leftShift, .shift), at: .milliseconds(200))
    #expect(repeats.fire(at: .milliseconds(500)) == (try key(a, .shift)))
    repeats.note(try key(KeyCode.leftShift, down: false), at: .milliseconds(550))
    #expect(repeats.fire(at: .milliseconds(600)) == (try key(a)))
  }

  @Test("repeats missed while the device was busy are skipped, not sent all at once")
  func missedSkipped() throws {
    var repeats = KeyRepeat()
    repeats.note(try key(a), at: .zero)
    #expect(repeats.fire(at: .seconds(1)) == (try key(a)))
    #expect(repeats.fire(at: .seconds(1)) == nil)
    #expect(repeats.next == .microseconds(1_083_331))
  }
}
