import Carbon.HIToolbox
import EchoWire
import Testing

@testable import EchoHost

struct SystemHotKeysTests {
  private let fn = Int(kEventKeyModifierFnMask)
  private let notificationCenter = SystemShortcut(code: UInt16(kVK_ANSI_N), modifiers: .function)

  @Test("a chord listed once and on may be posted")
  func listedOnce() {
    let listed = [SymbolicHotKey(code: kVK_ANSI_N, modifiers: fn, enabled: true)]
    #expect(SystemHotKeys.allows(notificationCenter, in: listed))
  }

  @Test("a chord listed once and off, not listed, or listed with other modifiers, is refused")
  func offOrMissing() {
    let off = SymbolicHotKey(code: kVK_ANSI_N, modifiers: fn, enabled: false)
    let plainN = SymbolicHotKey(code: kVK_ANSI_N, modifiers: 0, enabled: true)
    let shiftN = SymbolicHotKey(code: kVK_ANSI_N, modifiers: fn | shiftKey, enabled: true)
    #expect(!SystemHotKeys.allows(notificationCenter, in: [off]))
    #expect(!SystemHotKeys.allows(notificationCenter, in: []))
    #expect(!SystemHotKeys.allows(notificationCenter, in: [plainN, shiftN]))
  }

  @Test("a chord listed twice can't be told on or off, and may be posted, even with both listings off")
  func listedTwice() {
    let off = SymbolicHotKey(code: kVK_ANSI_N, modifiers: fn, enabled: false)
    #expect(SystemHotKeys.allows(notificationCenter, in: [off, off]))
  }
}
