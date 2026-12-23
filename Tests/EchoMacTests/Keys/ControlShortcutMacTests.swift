import EchoWire
import Testing

@testable import EchoFront
@testable import EchoMac

struct ControlShortcutMacTests {
  private func shortcut(_ code: UInt16, _ character: String, _ modifiers: Modifiers) -> ControlShortcut {
    ControlShortcut(keyCode: code, character: character, modifiers: modifiers)
  }

  private func refusal(_ shortcut: ControlShortcut, macOSKeeps: Set<KeyChord> = []) -> ControlShortcut.Refusal? {
    shortcut.refusal(kept: macOSKeeps.union(ControlShortcut.macOSFallback), ownKeys: MenuKeys.chords)
  }

  @Test("a shortcut macOS has on now is refused by its key's place and modifiers")
  func macOSHasOn() {
    let chosen = shortcut(KeyCode.c, "c", [.control, .option])
    #expect(refusal(chosen, macOSKeeps: [chosen.keyChord]) == .systemKeeps)
    #expect(refusal(chosen, macOSKeeps: [KeyChord(keyCode: KeyCode.c, modifiers: .control)]) == nil)
  }

  @Test("the shortcuts macOS ships with are refused when the ones it has on can't be read")
  func macOSShipsWith() {
    #expect(refusal(shortcut(KeyCode.tab, "\t", .command)) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.space, " ", .command)) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.escape, KeyCharacters.escape, [.option, .command])) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.f5, "\u{F708}", .command)) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.f5, "\u{F708}", [.option, .command])) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.f1, "\u{F704}", .control)) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.d, "d", [.control, .command])) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.slash, "/", [.shift, .command])) == .systemKeeps)
    #expect(refusal(shortcut(KeyCode.f, "f", [.function, .control])) == .systemKeeps)
  }

  @Test("⌘Esc and ⌘/, the control shortcuts the Mac and iOS start with, are ones macOS keeps neither")
  func standardsFree() {
    #expect(refusal(.standard) == nil)
    #expect(refusal(shortcut(KeyCode.slash, "/", .command)) == nil)
  }

  @Test("Zoom In as its key types it, ⇧⌘=, is one of Echo's menu keys, so no control shortcut takes it")
  @MainActor
  func zoomInTyped() {
    let typed = shortcut(24, "=", [.shift, .command])
    #expect(typed.refusal(kept: ControlShortcut.macOSFallback, ownKeys: MenuKeys.macChords) == .echoUses)
    let defaults = PreferenceDefaults.mac(macOSKeeps: [], setupDone: false)
    #expect(defaults.ownKeys.contains(MenuKeys.zoomInTyped))
  }

  @Test("⌘ on the keys of N, O and R can't be the control shortcut whatever a layout types there, and one kept is ⌘Esc")
  @MainActor
  func menuKeysByPlace() {
    for (code, letter) in [(KeyCode.n, "т"), (KeyCode.o, "щ"), (KeyCode.r, "к")] {
      let typed = shortcut(code, letter, .command)
      #expect(typed.refusal(kept: [], ownKeys: MenuKeys.macChords, ownChords: MenuKeys.byPlace) == .echoUses)
      let store = PreferenceStore.inMemory()
      Preferences(store).controlShortcut = typed
      #expect(Preferences(store).controlShortcut == .standard)
    }
  }
}
