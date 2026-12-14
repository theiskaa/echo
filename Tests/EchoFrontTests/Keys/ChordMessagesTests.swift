import EchoWire
import Testing

@testable import EchoFront

struct ChordMessagesTests {
  @Test("a command goes with its own modifiers alone, pressed in Apple's order and let go in turn, its letter typed")
  func modifiersAroundTheLetter() throws {
    let messages = ChordMessages.messages(letter: "5", code: KeyCode.tab, modifiers: [.command, .shift])
    let five = try #require(TypedText("5"))
    let expected: [InputMessage] = [
      .key(try #require(Key(code: KeyCode.leftShift, down: true, modifiers: .shift))),
      .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: [.shift, .command]))),
      .text(five),
      .key(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: .shift))),
      .key(try #require(Key(code: KeyCode.leftShift, down: false, modifiers: []))),
    ]
    #expect(messages == expected)
  }

  @Test("a command with no letter presses its key, down and up, with its modifiers held")
  func keyWithoutLetter() throws {
    let messages = ChordMessages.messages(letter: nil, code: KeyCode.space, modifiers: .command)
    let expected: [InputMessage] = [
      .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.space, down: true, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.space, down: false, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: []))),
    ]
    #expect(messages == expected)
  }
}
