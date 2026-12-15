import EchoWire
import Testing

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

  /// Whether it is a let go.
  var isLetGo: Bool {
    if case .letGo = self {
      return true
    }
    return false
  }
}
