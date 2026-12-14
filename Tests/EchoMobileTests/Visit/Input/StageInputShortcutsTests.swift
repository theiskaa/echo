import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputShortcutsTests {
  private let picture = CGSize(width: 100, height: 100)
  private let inside = CGPoint(x: 10, y: 10)

  @Test("More swaps the shortcut keys in and back, and a touch on the picture leaves them in")
  func swaps() {
    let (input, _) = StageInput.controlling()
    input.row(.press(.more), at: .zero)
    #expect(input.row.swapped)
    input.row(.lift(.more), at: .milliseconds(100))
    #expect(input.row.swapped)
    input.press(0, at: inside, in: picture, time: .seconds(1), by: .touch, reach: ClickCount.pointerReach)
    #expect(input.row.swapped)
    input.row(.press(.more), at: .seconds(2))
    #expect(!input.row.swapped)
  }

  @Test("a latch made on the person's keys stays through a swap and back, and the Keyboard key leaves the swap")
  func latchesSurvive() {
    let (input, _) = StageInput.controlling()
    input.tapRow(.shift)
    input.tapRow(.option, at: .seconds(1))
    input.tapRow(.option, at: .seconds(1) + .milliseconds(200))
    input.tapRow(.more, at: .seconds(2))
    #expect(input.row.latches[.shift] == .once)
    #expect(input.row.latches[.option] == .locked)
    input.row(.activate(.keyboard), at: .seconds(3))
    #expect(input.row.swapped)
    input.tapRow(.more, at: .seconds(4))
    #expect(input.row.latches[.shift] == .once)
    #expect(input.row.latches[.option] == .locked)
  }

  @Test("a shortcut key goes once as ⌘ with its letter alone, whatever is latched, and a lock stays locked")
  func commandGoesOnceAlone() throws {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.option)
    input.tapRow(.option, at: .milliseconds(200))
    input.tapRow(.more, at: .seconds(1))
    let before = sent.all.count
    input.row(.press(.macCommand(.undo)), at: .seconds(2))
    input.row(.lift(.macCommand(.undo)), at: .seconds(2) + .milliseconds(100))
    input.row(.cancel(.macCommand(.undo)), at: .seconds(2) + .milliseconds(100))
    let z = try #require(TypedText("z"))
    let after = Array(sent.all.dropFirst(before))
    #expect(after.filter { $0 == .text(z) }.count == 1)
    #expect(after.contains(try .key(KeyCode.leftCommand, true, .command)))
    #expect(!after.contains(try .key(KeyCode.leftCommand, true, [.command, .option])))
    #expect(input.row.latches[.option] == .locked)
  }

  @Test("VoiceOver's press of a shortcut key, as from the list of every key, goes once too")
  func activatedGoesOnce() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.activate(.macCommand(.screenshot)), at: .zero)
    let four = try #require(TypedText("4"))
    #expect(sent.all.filter { $0 == .text(four) }.count == 1)
    let at = try #require(sent.all.firstIndex(of: .text(four)))
    let chord = [
      try InputMessage.key(KeyCode.leftCommand, true, [.command, .shift]),
      try InputMessage.key(KeyCode.leftShift, true, [.command, .shift]),
    ]
    #expect(chord.contains(sent.all[at - 1]))
  }

  @Test("All Keys opens the list of every key and Done closes it; the row hiding closes it and swaps the keys back")
  func allKeys() {
    let (input, _) = StageInput.controlling()
    input.tapRow(.more)
    input.row(.press(.allKeys), at: .seconds(1))
    #expect(input.row.allKeys)
    input.row(.closeAllKeys, at: .seconds(2))
    #expect(!input.row.allKeys)
    input.row(.activate(.allKeys), at: .seconds(3))
    input.rowHidden()
    #expect(!input.row.allKeys)
    #expect(!input.row.swapped)
  }

  @Test("a shortcut key does nothing while watching")
  func watching() {
    let (input, sent) = StageInput.controlling()
    input.show(.watching)
    let before = sent.all.count
    input.row(.activate(.macCommand(.copy)), at: .zero)
    #expect(sent.all.count == before)
  }
}
