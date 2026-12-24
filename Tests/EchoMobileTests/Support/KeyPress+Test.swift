@testable import EchoMobile

extension KeyPress {
  /// A press as UIKit gives it, with `UIKeyModifierFlags`' bits and a HID usage.
  ///
  /// - Parameters:
  ///   - usage: The key's HID usage.
  ///   - flags: The modifiers' bits.
  ///   - characters: What the key types, with the modifiers.
  ///   - time: When.
  /// - Returns: The press.
  static func test(_ usage: Int, _ flags: Int = 0, _ characters: String = "", at time: Duration = .zero) -> KeyPress {
    KeyPress(usage: usage, flags: flags, characters: characters, typed: characters, time: time)
  }
}
