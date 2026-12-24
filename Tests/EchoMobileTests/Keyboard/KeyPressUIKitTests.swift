#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct KeyPressUIKitTests {
    @Test("a key's press is read as its usage, its modifiers' bits, what it types without and with them, and its time")
    func key() {
      let flags: UIKeyModifierFlags = [.shift, .command]
      let key = StubKey(.keyboardA, flags, typed: "A", unmodified: "a")
      let press = KeyPress(StubPress(key, at: 2.5))
      #expect(
        press == KeyPress(usage: 0x04, flags: flags.rawValue, characters: "a", typed: "A", time: .seconds(2.5))
      )
    }

    @Test("a press that is no key's, as a remote's button, is no key press")
    func noKey() {
      #expect(KeyPress(StubPress(nil)) == nil)
    }
  }
#endif
