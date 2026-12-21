import EchoFront
import EchoWire
import Testing

func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
  try #require(Key(code: code, down: down, modifiers: modifiers))
}

extension InputMessage {
  /// A key down or up with `modifiers`, as the stage sends it.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - down: Whether it goes down.
  ///   - modifiers: The modifiers down with it.
  /// - Returns: The message.
  /// - Throws: When `code` is no key.
  static func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> InputMessage {
    .key(try #require(Key(code: code, down: down, modifiers: modifiers)))
  }

  /// Text with the ⌘V down that pastes it, with `modifiers`, as the stage sends it.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - modifiers: The modifiers down with V.
  /// - Returns: The message.
  /// - Throws: When V with `modifiers` is no key, or can't paste.
  static func paste(_ text: ClipboardText, _ modifiers: Modifiers = .command) throws -> InputMessage {
    let key = try #require(Key(code: KeyCode.v, down: true, modifiers: modifiers))
    return .paste(try #require(PastedText(text, key: key)))
  }

  /// Whether it is a let go.
  var isLetGo: Bool {
    if case .letGo = self {
      return true
    }
    return false
  }
}
