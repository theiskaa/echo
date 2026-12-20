import EchoWire

extension InputMessage {
  /// Text pasted with `key`, as the input sends it; the key alone where the key can't paste, which no test expects.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - key: The key that pastes it.
  /// - Returns: The message.
  static func pasted(_ text: ClipboardText, with key: Key) -> InputMessage {
    guard let paste = PastedText(text, key: key) else {
      return .key(key)
    }
    return .paste(paste)
  }
}
