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
    from shown: SettingsSection = .picture,
    recording: Bool = false,
    pageHasKeys: Bool = false
  ) -> SettingsEvent? {
    SettingsKeys.event(
      keyCode: keyCode,
      characters: characters,
      modifiers: held,
      shown: shown,
      recording: recording,
      pageHasKeys: pageHasKeys
    )
  }

  @Test("↑ and ↓ turn to the section above or below the one shown, and leave other keys to the content")
  func arrows() {
    #expect(event(KeyCode.up) == .choose(.macs))
    #expect(event(KeyCode.down) == .choose(.keyboard))
    #expect(event(KeyCode.left) == nil)
    #expect(event(KeyCode.right) == nil)
    #expect(event(KeyCode.tab) == nil)
  }

  @Test("↑ on this Mac and ↓ on the last section stay there")
  func arrowsAtTheEnds() {
    #expect(event(KeyCode.up, from: .thisMac) == .choose(.thisMac))
    #expect(event(KeyCode.down, from: .permissions) == .choose(.permissions))
  }

  @Test("an arrow with a modifier, or while a shortcut is being recorded, goes on")
  func arrowsHeldOrRecording() {
    #expect(event(KeyCode.down, held: .shift) == nil)
    #expect(event(KeyCode.down, recording: true) == nil)
  }

  @Test("↑ and ↓ are a control's while one on the page has the keys, and ⌘ with a number still turns to its section")
  func arrowsOnAControl() {
    #expect(event(KeyCode.up, pageHasKeys: true) == nil)
    #expect(event(KeyCode.down, pageHasKeys: true) == nil)
    #expect(event(0, "2", held: .command, pageHasKeys: true) == .choose(.general))
    #expect(event(0, "[", held: .command, pageHasKeys: true) == .back)
  }

  @Test("⌘1 to ⌘6 turn to this Mac and each section in the sidebar's order")
  func numbers() {
    let sections = SettingsPresenter.sections
    #expect(sections.map(\.title) == ["This Mac", "General", "Devices", "Picture", "Keyboard", "Permissions"])
    for (index, section) in sections.enumerated() {
      #expect(event(0, "\(index + 1)", held: .command) == .choose(section))
    }
  }

  @Test("⌘[ and ⌘] go back and forward, and do nothing with another modifier or none")
  func backAndForward() {
    #expect(event(0, "[", held: .command) == .back)
    #expect(event(0, "]", held: .command) == .forward)
    #expect(event(0, "[") == nil)
    #expect(event(0, "]", held: [.command, .shift]) == nil)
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

  @Test("⌘ with a number is the shortcut's while one is being recorded")
  func recording() {
    #expect(event(0, "2", held: .command, recording: true) == nil)
  }
}
