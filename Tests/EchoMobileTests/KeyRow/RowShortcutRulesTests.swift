import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct RowShortcutRulesTests {
  @Test("a shortcut's keys read as macOS writes them, the modifiers in its order")
  func keys() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.command, .shift, .option], key: .delete)
    #expect(RowShortcutRules.keys(trash) == "⌥⇧⌘⌫")
    #expect(RowShortcutRules.keys(RowShortcut(id: "b", name: "", modifiers: .command, key: .left)) == "⌘←")
    #expect(RowShortcutRules.keys(RowShortcut(id: "c", name: "", modifiers: .command, key: .function(5))) == "⌘F5")
    #expect(RowShortcutRules.keys(RowShortcut(id: "d", name: "", modifiers: .command, key: .escape)) == "⌘Esc")
  }

  @Test("a shortcut with no name typed is named after its keys")
  func name() {
    #expect(RowShortcutRules.name(RowShortcut(id: "a", name: "  ", modifiers: .option, key: .right)) == "⌥→")
    #expect(RowShortcutRules.name(RowShortcut(id: "a", name: "Word", modifiers: .option, key: .right)) == "Word")
  }

  @Test("only the named keys and F1 to F19 can be a shortcut's key")
  func valid() {
    #expect(RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: [], key: .function(19))))
    #expect(!RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: .command, key: .paste)))
    #expect(!RowShortcutRules.isValid(RowShortcut(id: "a", name: "", modifiers: .command, key: .shift)))
  }

  @Test("⌥⇧⌘⌫ and ⌘F5 carry a line saying what they do without asking, and others none")
  func warnings() {
    let trash = RowShortcut(id: "a", name: "", modifiers: [.option, .shift, .command], key: .delete)
    #expect(RowShortcutRules.warning(trash) == .emptiesTrash)
    let voiceOver = RowShortcut(id: "b", name: "", modifiers: .command, key: .function(5))
    #expect(RowShortcutRules.warning(voiceOver) == .voiceOver)
    #expect(RowShortcutRules.warning(RowShortcut(id: "c", name: "", modifiers: .command, key: .delete)) == nil)
  }

  @Test("q typed with ⌃⌘ held would lock the Mac, and with ⇧⌘ or ⌥⇧⌘ log out of it")
  func typedCutsOff() {
    #expect(RowShortcutRules.cutsOff(typing: "q", with: [.control, .command]) == .locks)
    #expect(RowShortcutRules.cutsOff(typing: "q", with: [.shift, .command]) == .logsOut)
    #expect(RowShortcutRules.cutsOff(typing: "q", with: [.option, .shift, .command, .capsLock]) == .logsOut)
    #expect(RowShortcutRules.cutsOff(typing: "q", with: .command) == nil)
    #expect(RowShortcutRules.cutsOff(typing: "q", with: [.control, .option, .command]) == nil)
  }

  @Test("a capital Q gains ⇧, and a character outside ASCII may be the Q key, but other letters and longer text never")
  func typedCutsOffWhich() {
    #expect(RowShortcutRules.cutsOff(typing: "Q", with: .command) == .logsOut)
    #expect(RowShortcutRules.cutsOff(typing: "й", with: [.control, .command]) == .locks)
    #expect(RowShortcutRules.cutsOff(typing: "Й", with: .command) == .logsOut)
    #expect(RowShortcutRules.cutsOff(typing: "w", with: [.control, .command]) == nil)
    #expect(RowShortcutRules.cutsOff(typing: "qq", with: [.control, .command]) == nil)
  }
}
