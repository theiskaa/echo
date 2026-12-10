import EchoWire
import Testing

@testable import EchoFront

struct MenuKeysTests {
  @Test("⌘V is the paste, whatever Caps Lock and Fn are, and ⌥⇧⌘V or ⌘C isn't")
  func paste() {
    #expect(MenuKeys.isPaste("v", .command))
    #expect(MenuKeys.isPaste("V", [.command, .capsLock]))
    #expect(MenuKeys.isPaste("v", [.command, .function]))
    #expect(!MenuKeys.isPaste("v", []))
    #expect(!MenuKeys.isPaste("v", [.shift, .command]))
    #expect(!MenuKeys.isPaste("v", [.option, .shift, .command]))
    #expect(!MenuKeys.isPaste("c", .command))
    #expect(!MenuKeys.isPaste("", .command))
    #expect(!MenuKeys.isPaste(nil, .command))
  }
}
