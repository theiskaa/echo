import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct ControlShortcutMobileTests {
  @Test("every chord iOS keeps is refused as the system's")
  func keptRefused() {
    let kept: [(code: UInt16, character: String, modifiers: Modifiers)] = [
      (KeyCode.tab, "\t", .command), (KeyCode.space, " ", .command), (KeyCode.tab, "\t", [.shift, .command]),
      (KeyCode.screenshots[0], "3", [.shift, .command]), (KeyCode.period, ".", .command), (KeyCode.q, "q", .command),
      (KeyCode.f, "f", .command), (KeyCode.b, "b", .command), (KeyCode.h, "h", .command),
      (KeyCode.q, "q", [.control, .command]), (KeyCode.q, "q", [.shift, .command]),
      (KeyCode.q, "q", [.option, .shift, .command]),
    ]
    for (code, character, modifiers) in kept {
      let shortcut = ControlShortcut(keyCode: code, character: character, modifiers: modifiers)
      #expect(Self.refusal(shortcut) == ControlShortcut.Refusal.systemKeeps)
    }
  }

  @Test("the iOS default is ⌘/, and iOS's list and Echo's menu keys refuse neither it nor ⌃⌘`")
  func standard() {
    let slash = ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command)
    #expect(ControlShortcut.standard == slash)
    #expect(ControlShortcut.standard.shown == "⌘/")
    #expect(Self.refusal(.standard) == nil)
    let grave = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
    #expect(Self.refusal(grave) == nil)
  }

  @Test("⌘+, ⌘= and ⌘− zoom the picture, so they are Echo's own and refused as the control shortcut")
  func zoomKeysRefused() {
    for chord in [MobileMenuKeys.zoomIn, MobileMenuKeys.zoomInEqual, MobileMenuKeys.zoomOut] {
      #expect(MobileMenuKeys.chords.contains(chord))
    }
  }

  @Test("⌥Tab, ⇧⌥Tab and ⌥Space are Echo's own keys on iOS, whatever the remap switch says")
  func remappedKeysRefused() {
    let own: [(code: UInt16, character: String, modifiers: Modifiers)] = [
      (KeyCode.tab, "\t", .option), (KeyCode.tab, "\t", [.shift, .option]), (KeyCode.space, " ", .option),
    ]
    for (code, character, modifiers) in own {
      let shortcut = ControlShortcut(keyCode: code, character: character, modifiers: modifiers)
      #expect(Self.refusal(shortcut) == ControlShortcut.Refusal.echoUses)
      let typed = ShortcutTyped.of(
        keyCode: code,
        character: character,
        modifiers: modifiers,
        kept: ControlShortcut.iOSKept,
        ownKeys: MobileMenuKeys.chords
      )
      #expect(typed == .refused(shortcut, .echoUses))
    }
  }

  // Why iOS refuses a shortcut as the control shortcut, as it reads the one kept.
  private static func refusal(_ shortcut: ControlShortcut) -> ControlShortcut.Refusal? {
    shortcut.refusal(kept: PreferenceDefaults.mobile.systemKeeps, ownKeys: PreferenceDefaults.mobile.ownKeys)
  }
}
