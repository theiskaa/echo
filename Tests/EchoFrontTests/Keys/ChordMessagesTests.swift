import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct ChordMessagesTests {
  @Test("a command goes with its own modifiers alone, pressed in Apple's order and let go in turn, its letter typed")
  func modifiersAroundTheLetter() throws {
    let messages = ChordMessages.messages((.character("5"), [.command, .shift]))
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
    let messages = ChordMessages.messages(MacCommandKeys.spotlight)
    let expected: [InputMessage] = [
      .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.space, down: true, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.space, down: false, modifiers: .command))),
      .key(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: []))),
    ]
    #expect(messages == expected)
  }

  @Test("every one of the Mac's commands presses a key besides its modifiers", arguments: MacCommand.allCases)
  func everyCommandPresses(_ command: MacCommand) {
    let chord = MacCommandKeys.chord(command)
    let modifiersAlone = 2 * KeyCharacters.symbolList(chord.modifiers).count
    #expect(ChordMessages.messages(chord).count > modifiersAlone)
  }

  @Test("every modifier goes down by its left key in the order control, option, shift, command, and up in reverse")
  func everyModifierInOrder() throws {
    let messages = ChordMessages.messages((.tab, [.command, .shift, .option, .control]))
    let all: Modifiers = [.control, .option, .shift, .command]
    let expected: [InputMessage] = [
      .key(try #require(Key(code: KeyCode.leftControl, down: true, modifiers: .control))),
      .key(try #require(Key(code: KeyCode.leftOption, down: true, modifiers: [.control, .option]))),
      .key(try #require(Key(code: KeyCode.leftShift, down: true, modifiers: [.control, .option, .shift]))),
      .key(try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: all))),
      .key(try #require(Key(code: KeyCode.tab, down: true, modifiers: all))),
      .key(try #require(Key(code: KeyCode.tab, down: false, modifiers: all))),
      .key(try #require(Key(code: KeyCode.leftCommand, down: false, modifiers: [.control, .option, .shift]))),
      .key(try #require(Key(code: KeyCode.leftShift, down: false, modifiers: [.control, .option]))),
      .key(try #require(Key(code: KeyCode.leftOption, down: false, modifiers: .control))),
      .key(try #require(Key(code: KeyCode.leftControl, down: false, modifiers: .capsLock))),
    ]
    #expect(ChordMessages.messages((.tab, all), staying: .capsLock) == expected)
    #expect(messages.count == expected.count)
  }
}
