import EchoFront
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

struct MobileShortcutTests {
  @Test("a shortcut iPadOS keeps is refused")
  func keptRefused() {
    let kept: [(code: UInt16, modifiers: Modifiers)] = [
      (KeyCode.tab, .command), (KeyCode.space, .command), (KeyCode.tab, [.shift, .command]),
    ]
    for (code, modifiers) in kept {
      let shortcut = ControlShortcut(keyCode: code, character: code == KeyCode.tab ? "\t" : " ", modifiers: modifiers)
      #expect(shortcut.mobileRefusal == ControlShortcut.Refusal.systemKeeps)
    }
    let screenshot = ControlShortcut(keyCode: KeyCode.screenshots[0], character: "3", modifiers: [.shift, .command])
    #expect(screenshot.mobileRefusal == ControlShortcut.Refusal.systemKeeps)
  }

  @Test("⌘. is never accepted on iPad")
  func commandPeriodRefused() {
    let shortcut = ControlShortcut(keyCode: KeyCode.period, character: ".", modifiers: .command)
    #expect(shortcut.mobileRefusal == ControlShortcut.Refusal.systemKeeps)
  }

  @Test("⌘F, ⌘B and ⌘H are refused on iPad")
  func findBoldHomeRefused() {
    for (code, character) in [(KeyCode.f, "f"), (KeyCode.b, "b"), (KeyCode.h, "h")] {
      let shortcut = ControlShortcut(keyCode: code, character: character, modifiers: .command)
      #expect(shortcut.mobileRefusal != nil)
    }
  }

  @Test("the iPad's default is ⌃⌘` and the Mac's stays ⌘Esc")
  func defaults() {
    #expect(ControlShortcut.mobileStandard.shown == "⌃⌘`")
    #expect(ControlShortcut.standard.keyCode == KeyCode.escape)
    #expect(ControlShortcut.standard.modifiers == .command)
  }

  @Test("⌃⌘` is refused by neither system's list nor Echo's menu keys")
  func standardAccepted() {
    let shortcut = ControlShortcut.mobileStandard
    #expect(shortcut.mobileRefusal == nil)
    #expect(shortcut.refusal(kept: ControlShortcut.macOSFallback) == nil)
  }

  @Test("⌥Tab, ⇧⌥Tab and ⌥Space are Echo's own keys on iOS, whatever the remap switch says")
  func remappedKeysRefused() {
    let own: [(code: UInt16, character: String, modifiers: Modifiers)] = [
      (KeyCode.tab, "\t", .option), (KeyCode.tab, "\t", [.shift, .option]), (KeyCode.space, " ", .option),
    ]
    for (code, character, modifiers) in own {
      let shortcut = ControlShortcut(keyCode: code, character: character, modifiers: modifiers)
      #expect(shortcut.mobileRefusal == ControlShortcut.Refusal.echoUses)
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

  @Test("⌘Q is refused on iOS as iPadOS's own, which closes the app's windows")
  func quitKept() {
    let quit = ControlShortcut(keyCode: KeyCode.q, character: "q", modifiers: .command)
    #expect(quit.mobileRefusal == ControlShortcut.Refusal.systemKeeps)
  }
}
