import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct CaretFollowTests {
  @Test("the person's pan pauses the caret until the next key")
  func panPauses() {
    var follow = CaretFollow()
    #expect(follow.follows(at: .seconds(1), keyboardUp: true))
    follow.handMoved()
    #expect(!follow.follows(at: .seconds(2), keyboardUp: true))
    follow.typed(at: .seconds(3))
    #expect(follow.follows(at: .seconds(3), keyboardUp: true))
  }

  @Test("a caret moving by itself moves nothing")
  func caretAloneMovesNothing() {
    let follow = CaretFollow()
    #expect(!follow.follows(at: .seconds(10), keyboardUp: false))
  }

  @Test("a key typed on a hardware keyboard follows the caret for a moment after")
  func hardwareKeys() {
    var follow = CaretFollow()
    follow.typed(at: .seconds(10))
    #expect(follow.follows(at: .seconds(11), keyboardUp: false))
    #expect(!follow.follows(at: .seconds(10) + CaretFollow.typingWindow, keyboardUp: false))
  }

  // A key going down with `modifiers`.
  private func key(_ code: UInt16, _ modifiers: Modifiers) throws -> Key {
    try #require(Key(code: code, down: true, modifiers: modifiers))
  }

  @Test("characters, Delete, Return, arrows and their ⌘ or ⌥ moves are typing; shortcuts and modifiers alone are not")
  func typing() throws {
    let letter = try #require(TypedText("a"))
    #expect(CaretFollow.isTyping(.key(try key(0, [])), held: []))
    #expect(CaretFollow.isTyping(.key(try key(0, .shift)), held: .shift))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.left, .command)), held: .command))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.delete, .option)), held: .option))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.returnKey, [])), held: []))
    #expect(CaretFollow.isTyping(.text(letter), held: []))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.c, .command)), held: .command))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.v, .control)), held: .control))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.leftCommand, .command)), held: .command))
    #expect(!CaretFollow.isTyping(.key(try #require(Key(code: 0, down: false, modifiers: []))), held: []))
    #expect(!CaretFollow.isTyping(.text(letter), held: .command))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.tab, [])), held: []))
    #expect(!CaretFollow.isTyping(.key(try key(KeyCode.tab, .command)), held: .command))
  }
}
