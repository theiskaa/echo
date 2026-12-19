import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMac

@MainActor
struct SettingsKeysTests {
  private func event(
    _ keyCode: UInt16,
    _ characters: String? = nil,
    held: Modifiers = [],
    typing: Bool = false,
    recording: Bool = false
  ) -> SettingsEvent? {
    SettingsKeys.event(
      keyCode: keyCode,
      characters: characters,
      modifiers: held,
      typing: typing,
      recording: recording
    )
  }

  @Test("↑ and ↓ turn to the previous and next section, as ⌘[ and ⌘] do, and leave other keys to the content")
  func arrows() {
    #expect(event(KeyCode.up) == .previous)
    #expect(event(KeyCode.down) == .next)
    #expect(event(KeyCode.tab) == nil)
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
      #expect(event(0, "\(index + 1)", held: .command) == .choose(section))
      #expect(event(0, "\(index + 1)", held: .command, typing: true) == .choose(section))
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

  @Test("⌘[ and ⌘] turn to the previous and next section, and nothing answers while a shortcut is being recorded")
  func previousNextAndRecording() {
    #expect(event(0, "[", held: .command, typing: true) == .previous)
    #expect(event(0, "]", held: .command) == .next)
    #expect(event(0, "2", held: .command, recording: true) == nil)
    #expect(event(0, "[", held: .command, recording: true) == nil)
  }
}
