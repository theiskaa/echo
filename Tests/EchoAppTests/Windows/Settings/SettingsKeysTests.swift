import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoApp

@MainActor
struct SettingsKeysTests {
  private func event(
    _ keyCode: UInt16,
    _ characters: String? = nil,
    held: Modifiers = [],
    from: SettingsSection = .sharing,
    typing: Bool = false,
    recording: Bool = false
  ) -> SettingsEvent? {
    SettingsKeys.event(
      keyCode: keyCode,
      characters: characters,
      modifiers: held,
      typing: typing,
      recording: recording,
      from: from
    )
  }

  @Test("↑ and ↓ turn to the section before or after, staying at either end, and leave other keys to the content")
  func arrows() {
    #expect(event(KeyCode.down, from: .sharing) == .choose(.macs))
    #expect(event(KeyCode.up, from: .macs) == .choose(.sharing))
    #expect(event(KeyCode.up, from: .sharing) == .choose(.sharing))
    #expect(event(KeyCode.down, from: .about) == .choose(.about))
    #expect(event(KeyCode.tab, from: .macs) == nil)
  }

  @Test("an arrow with a modifier, while a field takes the keys, or while a shortcut is being recorded, goes on")
  func arrowsHeldTypingOrRecording() {
    #expect(event(KeyCode.down, held: .shift) == nil)
    #expect(event(KeyCode.down, typing: true) == nil)
    #expect(event(KeyCode.down, recording: true) == nil)
  }

  @Test("⌘1 to ⌘N turn to each section in the sidebar's order, even while a field takes the keys")
  func numbers() {
    let sections = SettingsPresenter.sections
    #expect(sections == [.sharing, .macs, .picture, .keyboard, .about])
    for (index, section) in sections.enumerated() {
      #expect(event(0, "\(index + 1)", held: .command, from: .about) == .choose(section))
      #expect(event(0, "\(index + 1)", held: .command, from: .about, typing: true) == .choose(section))
    }
  }

  @Test("⌘ with a number past the last section, ⌘0, or a number with another modifier or none does nothing")
  func numbersOutOfRange() {
    for number in (SettingsPresenter.sections.count + 1)...9 {
      #expect(event(0, "\(number)", held: .command) == nil)
    }
    #expect(event(0, "0", held: .command) == nil)
    #expect(event(0, "2", held: [.command, .shift]) == nil)
    #expect(event(0, "2", held: [.command, .option]) == nil)
    #expect(event(0, "2") == nil)
  }

  @Test("⌘[ and ⌘] go back and forward, and no Settings key answers while a shortcut is being recorded")
  func backForwardAndRecording() {
    #expect(event(0, "[", held: .command, typing: true) == .back)
    #expect(event(0, "]", held: .command) == .forward)
    #expect(event(0, "2", held: .command, recording: true) == nil)
    #expect(event(0, "[", held: .command, recording: true) == nil)
  }
}
