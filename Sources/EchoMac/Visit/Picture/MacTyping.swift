import EchoFront
import EchoWire

/// Which keys that go to the other Mac are the person typing, as a Mac's keyboard types them: those iOS counts
/// (``CaretFollow/isTyping(_:held:)``), but for keys that put no text in and move no caret on a Mac, as Escape, the
/// function keys, Help, Home, End, Page Up and Page Down, which scroll a Mac's text without moving its caret, and the
/// arrows with ⌃, which Mission Control and Spaces keep. ⌘← and ⌥⌫ still move through text and edit it. Pure.
nonisolated enum MacTyping {
  // Keys that put no text in and move no caret on a Mac, whatever goes with them.
  private static let untyped: Set<UInt16> = Set([KeyCode.escape] + KeyCode.functionKeys)
    .union(KeyCode.laterFunctionKeys)
    .union(KeyCode.navigation.subtracting([KeyCode.forwardDelete]))

  /// Whether a key that went to the other Mac is the person typing.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it is.
  static func isTyping(_ key: Key) -> Bool {
    guard !untyped.contains(key.code) else {
      return false
    }
    guard !KeyCode.arrows.contains(key.code) || !key.modifiers.contains(.control) else {
      return false
    }
    return CaretFollow.isTyping(.key(key), held: key.modifiers)
  }
}
