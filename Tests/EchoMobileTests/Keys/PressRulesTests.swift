import EchoWire
import Testing

@testable import EchoMobile

struct PressRulesTests {
  private let period = 0x37
  private let escape = 0x29

  @Test("⌘. that iPadOS turned into Escape reaches the Mac as ⌘.")
  func commandPeriod() {
    #expect(PressRules.modifiers(usage: period, isEscape: true, flags: [], held: .command) == .command)
    #expect(
      PressRules.modifiers(usage: period, isEscape: true, flags: [], held: [.shift, .command]) == [.shift, .command]
    )
  }

  @Test("the Esc key itself stays Esc")
  func escapeStays() {
    #expect(PressRules.modifiers(usage: escape, isEscape: true, flags: [], held: .command) == [])
    #expect(PressRules.modifiers(usage: escape, isEscape: true, flags: .command, held: .command) == .command)
  }

  @Test("a period typed with no ⌘ held stays a period")
  func periodStays() {
    #expect(PressRules.modifiers(usage: period, isEscape: false, flags: [], held: []) == [])
    #expect(PressRules.modifiers(usage: period, isEscape: false, flags: .shift, held: .shift) == .shift)
  }

  @Test("only ⌘V is passed on to UIKit while controlling")
  func onlyPaste() {
    #expect(PressRules.passesOn(characters: "v", modifiers: .command, controlling: true))
    #expect(PressRules.passesOn(characters: "V", modifiers: [.command, .capsLock], controlling: true))
    #expect(!PressRules.passesOn(characters: "v", modifiers: [], controlling: true))
    #expect(!PressRules.passesOn(characters: "v", modifiers: [.shift, .command], controlling: true))
    #expect(!PressRules.passesOn(characters: "c", modifiers: .command, controlling: true))
    #expect(!PressRules.passesOn(characters: "", modifiers: .command, controlling: true))
  }

  @Test("⌥⇧⌘V goes to the Mac as keys")
  func pasteAndMatchStyle() {
    #expect(!PressRules.passesOn(characters: "v", modifiers: [.option, .shift, .command], controlling: true))
  }

  @Test("while only watching, every press goes on to the system, so Echo's own menu keys work")
  func watchingPassesAll() {
    #expect(PressRules.passesOn(characters: "w", modifiers: .command, controlling: false))
    #expect(PressRules.passesOn(characters: "", modifiers: .shift, controlling: false))
  }

  @Test("while controlling the system's actions but the paste stop at the stage, and none while watching")
  func systemActionsStop() {
    for action in ["copy:", "cut:", "selectAll:", "undo:", "redo:", "find:", "toggleBoldface:"] {
      #expect(PressRules.stops(action: action, controlling: true))
      #expect(!PressRules.stops(action: action, controlling: false))
    }
    #expect(!PressRules.stops(action: "paste:", controlling: true))
  }

  @Test("an action of Echo's own menu items, not the system's, is found as ever while controlling")
  func ownActionsFound() {
    #expect(!PressRules.stops(action: "performCommand:", controlling: true))
  }
}
