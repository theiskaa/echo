import Carbon.HIToolbox
import EchoWire
import Testing

@testable import EchoHost

struct SymbolicHotKeysTests {
  @Test("a listed shortcut reads once into its key and modifiers: Carbon's bits, fn among them, and no key for none")
  func readOnce() {
    let fn = Int(kEventKeyModifierFnMask)
    let fill = SymbolicHotKeys.hotKey(code: kVK_ANSI_F, carbon: controlKey | fn, enabled: true)
    #expect(fill == SymbolicHotKey(code: UInt16(kVK_ANSI_F), modifiers: [.control, .function], enabled: true))
    let all = SymbolicHotKeys.hotKey(code: kVK_ANSI_Q, carbon: cmdKey | shiftKey | optionKey, enabled: false)
    #expect(all == SymbolicHotKey(code: UInt16(kVK_ANSI_Q), modifiers: [.command, .shift, .option], enabled: false))
    #expect(SymbolicHotKeys.hotKey(code: Int(UInt16.max), carbon: cmdKey, enabled: true).code == nil)
  }
}
