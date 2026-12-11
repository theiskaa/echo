import EchoWire
import Testing

@testable import EchoMobile

struct CommandPeriodTests {
  private let period = 0x37
  private let escape = 0x29

  @Test("⌘. that iPadOS turned into Escape reaches the Mac as ⌘.")
  func commandPeriod() {
    #expect(CommandPeriod.modifiers(usage: period, isEscape: true, flags: [], held: .command) == .command)
    #expect(
      CommandPeriod.modifiers(usage: period, isEscape: true, flags: [], held: [.shift, .command]) == [.shift, .command]
    )
  }

  @Test("the Esc key itself stays Esc")
  func escapeStays() {
    #expect(CommandPeriod.modifiers(usage: escape, isEscape: true, flags: [], held: .command) == [])
    #expect(CommandPeriod.modifiers(usage: escape, isEscape: true, flags: .command, held: .command) == .command)
  }

  @Test("a period typed with no ⌘ held stays a period")
  func periodStays() {
    #expect(CommandPeriod.modifiers(usage: period, isEscape: false, flags: [], held: []) == [])
    #expect(CommandPeriod.modifiers(usage: period, isEscape: false, flags: .shift, held: .shift) == .shift)
  }

  @Test("a key's character is the Mac's, and the period key iPadOS made an Escape types its period")
  func characters() {
    #expect(CommandPeriod.character("v", usage: 0x19) == "v")
    #expect(CommandPeriod.character("UIKeyInputUpArrow", usage: 0x52) == "\u{F700}")
    #expect(CommandPeriod.character(MobileKeyCharacters.escape, usage: period) == ".")
    #expect(CommandPeriod.character(MobileKeyCharacters.escape, usage: escape) == "\u{1b}")
  }
}
