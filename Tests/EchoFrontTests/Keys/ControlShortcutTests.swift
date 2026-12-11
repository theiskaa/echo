import EchoWire
import Testing

@testable import EchoFront

struct ControlShortcutTests {
  private func shortcut(_ code: UInt16, _ character: String, _ modifiers: Modifiers) -> ControlShortcut {
    ControlShortcut(keyCode: code, character: character, modifiers: modifiers)
  }

  private func refusal(_ shortcut: ControlShortcut) -> ControlShortcut.Refusal? {
    shortcut.refusal(kept: [], ownKeys: MenuKeys.chords)
  }

  @Test("a shortcut needs ⌘, ⌃ or ⌥: a bare key, or one with Shift or Fn alone, must reach the other Mac")
  func needsModifier() {
    #expect(refusal(shortcut(KeyCode.c, "c", [])) == .needsModifier)
    #expect(refusal(shortcut(KeyCode.c, "c", .shift)) == .needsModifier)
    #expect(refusal(shortcut(KeyCode.c, "c", .function)) == .needsModifier)
    #expect(refusal(shortcut(KeyCode.c, "c", [.control, .option])) == nil)
    #expect(refusal(shortcut(KeyCode.escape, KeyCharacters.escape, .command)) == nil)
  }

  @Test("a shortcut one of Echo's menus answers is refused, by its character as the menu matches it")
  func echoUses() {
    #expect(refusal(shortcut(KeyCode.q, "q", .command)) == .echoUses)
    #expect(refusal(shortcut(1, "s", [.control, .command])) == .echoUses)
    #expect(refusal(shortcut(4, "h", [.option, .command])) == .echoUses)
    #expect(refusal(shortcut(4, "h", [.control, .command])) == nil)
  }

  @Test("Fn counts on a key whose events don't carry it, and never on one whose events always do")
  func function() {
    let fill = shortcut(KeyCode.f, "f", [.function, .control])
    #expect(fill.matches(KeyCode.f, [.function, .control]))
    #expect(!fill.matches(KeyCode.f, .control))
    let f6 = shortcut(97, "\u{F709}", [.function, .control, .option])
    #expect(f6.modifiers == [.control, .option])
    #expect(f6.matches(97, [.control, .option]))
    #expect(f6.matches(97, [.control, .option, .function]))
  }

  @Test("the shortcut is written as macOS writes it, a keypad key apart from the number row's")
  func written() {
    let commandEscape = shortcut(KeyCode.escape, KeyCharacters.escape, .command)
    #expect(commandEscape.shown == "⌘Esc")
    #expect(commandEscape.capped == "⌘ Esc")
    #expect(shortcut(KeyCode.c, "c", [.command, .option, .control]).shown == "⌃⌥⌘C")
    #expect(shortcut(KeyCode.f5, "\u{F708}", [.control, .shift]).shown == "⌃⇧F5")
    #expect(shortcut(KeyCode.space, " ", .option).shown == "⌥Space")
    #expect(shortcut(KeyCode.f, "f", [.function, .control]).shown == "fn⌃F")
    #expect(shortcut(83, "1", .control).shown == "⌃Keypad 1")
    #expect(shortcut(18, "1", .control).shown == "⌃1")
    #expect(shortcut(114, "\u{F746}", .control).shown == "⌃Help")
    #expect(shortcut(71, "\u{F739}", .control).shown == "⌃⌧")
  }

  @Test("a key matches with Caps Lock on, and not with a modifier more or less")
  func matches() {
    let chosen = shortcut(KeyCode.c, "c", [.control, .option])
    #expect(chosen.matches(KeyCode.c, [.control, .option, .capsLock]))
    #expect(!chosen.matches(KeyCode.c, [.control, .option, .command]))
    #expect(!chosen.matches(KeyCode.c, .control))
    #expect(!chosen.matches(9, [.control, .option]))
  }
}
