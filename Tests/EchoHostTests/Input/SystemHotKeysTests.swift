import Carbon.HIToolbox
import EchoWire
import Testing

@testable import EchoHost

struct SystemHotKeysTests {
  private let n = UInt16(kVK_ANSI_N)
  private let notificationCenter = SystemShortcut(code: UInt16(kVK_ANSI_N), modifiers: .function)

  @Test("a chord listed once and on may be posted")
  func listedOnce() {
    let listed = [SymbolicHotKey(code: n, modifiers: .function, enabled: true)]
    #expect(SystemHotKeys.allows(notificationCenter, in: listed))
  }

  @Test("a chord listed once and off, not listed, or listed with other modifiers, is refused")
  func offOrMissing() {
    let off = SymbolicHotKey(code: n, modifiers: .function, enabled: false)
    let plainN = SymbolicHotKey(code: n, modifiers: [], enabled: true)
    let shiftN = SymbolicHotKey(code: n, modifiers: [.function, .shift], enabled: true)
    #expect(!SystemHotKeys.allows(notificationCenter, in: [off]))
    #expect(!SystemHotKeys.allows(notificationCenter, in: []))
    #expect(!SystemHotKeys.allows(notificationCenter, in: [plainN, shiftN]))
  }

  @Test("a chord listed twice can't be told on or off, and may be posted, even with both listings off")
  func listedTwice() {
    let off = SymbolicHotKey(code: n, modifiers: .function, enabled: false)
    #expect(SystemHotKeys.allows(notificationCenter, in: [off, off]))
  }
}
