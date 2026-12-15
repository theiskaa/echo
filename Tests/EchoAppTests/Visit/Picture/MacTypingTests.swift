import EchoFront
import EchoWire
import Testing

@testable import EchoApp

struct MacTypingTests {
  private func key(_ code: UInt16, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: true, modifiers: modifiers))
  }

  @Test("letters, Return, Delete and the arrows are typing on a Mac, with ⌘ or ⌥ as they move through text")
  func typing() throws {
    #expect(MacTyping.isTyping(try key(KeyCode.c)))
    #expect(MacTyping.isTyping(try key(KeyCode.returnKey)))
    #expect(MacTyping.isTyping(try key(KeyCode.left, .command)))
    #expect(MacTyping.isTyping(try key(KeyCode.delete, .option)))
    #expect(MacTyping.isTyping(try key(KeyCode.forwardDelete)))
    #expect(MacTyping.isTyping(try key(KeyCode.up, .shift)))
  }

  @Test("Escape, the function keys, Home, End and the pages, and the arrows with ⌃ are no typing on a Mac")
  func notTyping() throws {
    #expect(!MacTyping.isTyping(try key(KeyCode.escape)))
    #expect(!MacTyping.isTyping(try key(KeyCode.f5)))
    #expect(!MacTyping.isTyping(try key(KeyCode.f1, .function)))
    #expect(!MacTyping.isTyping(try key(KeyCode.home)))
    #expect(!MacTyping.isTyping(try key(KeyCode.pageDown)))
    #expect(!MacTyping.isTyping(try key(KeyCode.up, .control)))
    #expect(!MacTyping.isTyping(try key(KeyCode.right, [.control, .command])))
    #expect(!MacTyping.isTyping(try key(KeyCode.c, .command)))
  }

  @Test("the keys iOS counts as typing are counted there as before")
  func iOSUnchanged() throws {
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.escape)), held: []))
    #expect(CaretFollow.isTyping(.key(try key(KeyCode.up, .control)), held: .control))
  }
}
