import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowWaitingTests {
  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  @Test("a key in a scrolling middle sends nothing as the finger lands, and goes down and up at the lift")
  func tapAtLift() throws {
    var row = KeyRowPresses()
    row.landed(.tab, at: .zero)
    let down = row.press(.tab, at: .milliseconds(120), held: [])
    let up = row.lift(.tab, at: .milliseconds(120), held: [])
    #expect(try down + up == [key(KeyCode.tab, true), key(KeyCode.tab, false)])
  }

  @Test("a modifier tapped in a scrolling middle counts its tap from the landing, so it latches for the next key")
  func modifierTapFromLanding() throws {
    var row = KeyRowPresses()
    row.landed(.shift, at: .zero)
    _ = row.press(.shift, at: .milliseconds(150), held: [])
    _ = row.lift(.shift, at: .milliseconds(150), held: [])
    #expect(row.shown.latches[.shift] == .once)
  }

  @Test("another input while a modifier waits makes it a hold at once, its down first")
  func interruptMakesAHold() throws {
    var row = KeyRowPresses()
    row.landed(.shift, at: .zero)
    #expect(try row.interrupt(held: []) == [key(KeyCode.leftShift, true, .shift)])
    #expect(row.press(.shift, at: .milliseconds(400), held: []).isEmpty)
    #expect(try row.lift(.shift, at: .seconds(1), held: []) == [key(KeyCode.leftShift, false)])
    #expect(row.shown.latches[.shift] == .off)
  }

  @Test("two modifiers waiting under two fingers both go down ahead of another input, and each comes up at its lift")
  func twoWaiting() throws {
    var row = KeyRowPresses()
    row.landed(.shift, at: .zero)
    row.landed(.option, at: .milliseconds(50))
    #expect(
      try row.interrupt(held: []) == [
        key(KeyCode.leftOption, true, [.option, .shift]), key(KeyCode.leftShift, true, [.option, .shift]),
      ]
    )
    #expect(row.press(.shift, at: .milliseconds(400), held: []).isEmpty)
    #expect(try row.lift(.shift, at: .seconds(1), held: []) == [key(KeyCode.leftShift, false, .option)])
    #expect(row.press(.option, at: .milliseconds(400), held: []).isEmpty)
    #expect(try row.lift(.option, at: .seconds(1), held: []) == [key(KeyCode.leftOption, false)])
  }

  @Test("a modifier a waiting touch put down comes up when its touch is cancelled or the row hides")
  func waitingDownLetUp() throws {
    var row = KeyRowPresses()
    row.landed(.shift, at: .zero)
    _ = row.interrupt(held: [])
    #expect(try row.cancel(.shift, held: []) == [key(KeyCode.leftShift, false)])
    row.landed(.shift, at: .seconds(1))
    _ = row.interrupt(held: [])
    #expect(try row.hidden(held: []) == [key(KeyCode.leftShift, false)])
  }

  @Test("a waiting key the scroll takes sends nothing")
  func cancelledWhileWaiting() {
    var row = KeyRowPresses()
    row.landed(.tab, at: .zero)
    #expect(row.cancel(.tab, held: []).isEmpty)
    #expect(row.lift(.tab, at: .milliseconds(100), held: []).isEmpty)
  }

  @Test("a shortcut presses its modifiers, then its key, and lets them up after it")
  func shortcut() throws {
    var row = KeyRowPresses()
    row.shortcuts = ["a": RowShortcut(id: "a", name: "", modifiers: .option, key: .left)]
    let down = row.press(.shortcut("a"), at: .zero, held: [])
    #expect(try down == [key(KeyCode.leftOption, true, .option), key(123, true, .option)])
    let up = row.lift(.shortcut("a"), at: .milliseconds(100), held: [])
    #expect(try up == [key(123, false, .option), key(KeyCode.leftOption, false)])
  }

  @Test("a shortcut cut short lets its key and its modifiers up")
  func shortcutCancelled() throws {
    var row = KeyRowPresses()
    row.shortcuts = ["a": RowShortcut(id: "a", name: "", modifiers: [.option, .shift], key: .right)]
    _ = row.press(.shortcut("a"), at: .zero, held: [])
    let up = row.cancel(.shortcut("a"), held: [])
    #expect(up.count == 3)
    #expect(up.last?.modifiers == [])
    #expect(up.allSatisfy { !$0.down })
  }

  @Test("a modifier latched before a shortcut joins it and isn't pressed again")
  func shortcutWithLatch() throws {
    var row = KeyRowPresses()
    row.shortcuts = ["a": RowShortcut(id: "a", name: "", modifiers: [.option, .command], key: .left)]
    _ = row.press(.command, at: .zero, held: [])
    _ = row.lift(.command, at: .milliseconds(100), held: [])
    let down = row.press(.shortcut("a"), at: .milliseconds(300), held: [])
    #expect(try down == [key(KeyCode.leftOption, true, [.option, .command]), key(123, true, [.option, .command])])
  }

  @Test("a shortcut no longer kept sends nothing")
  func shortcutGone() {
    var row = KeyRowPresses()
    #expect(row.press(.shortcut("gone"), at: .zero, held: []).isEmpty)
  }
}
