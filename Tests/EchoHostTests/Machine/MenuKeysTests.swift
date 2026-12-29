import Carbon.HIToolbox
import Testing

@testable import EchoHost

struct MenuKeysTests {
  @Test("a shortcut is written as a menu writes it: its modifiers in order, then the key, or its sign")
  func written() {
    #expect(MenuKeys.text(character: "s", glyph: nil, modifiers: 0) == "⌘S")
    #expect(MenuKeys.text(character: "S", glyph: 0, modifiers: 1 | 2 | 4) == "⌃⌥⇧⌘S")
    #expect(MenuKeys.text(character: "\u{F702}", glyph: kMenuLeftArrowGlyph, modifiers: 2) == "⌥⌘←")
    #expect(MenuKeys.text(character: nil, glyph: kMenuF1Glyph + 4, modifiers: 8) == "F5")
  }

  @Test("a command with no key, or one with no sign, shows no shortcut rather than its modifiers alone")
  func none() {
    #expect(MenuKeys.text(character: nil, glyph: nil, modifiers: 0).isEmpty)
    #expect(MenuKeys.text(character: "", glyph: 0, modifiers: 1).isEmpty)
    #expect(MenuKeys.text(character: "\u{F739}", glyph: 0, modifiers: 0).isEmpty)
    #expect(MenuKeys.text(character: "\r", glyph: nil, modifiers: 0).isEmpty)
  }
}
