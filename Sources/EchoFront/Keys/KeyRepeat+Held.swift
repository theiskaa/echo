import EchoWire

extension KeyRepeat {
  // The keys that move and select, which repeat with ⌘ or ⌃ too: the arrows, Home, End, Page Up and Page Down.
  private static let moving = KeyCode.arrows.union([KeyCode.home, KeyCode.end, KeyCode.pageUp, KeyCode.pageDown])

  /// Whether a key held on a keyboard repeats on the shared Mac: typing, deleting and moving do, a command doesn't. A
  /// key with ⌘ or ⌃ is a command, as ⌘W, ⌘Q, ⌘Delete or ⌃D, which held would close, quit, delete or end one thing
  /// after another; only the keys that move and select repeat with them.
  ///
  /// - Parameter key: The key going down, with the modifiers it went with.
  /// - Returns: Whether it repeats while held.
  package static func repeats(_ key: Key) -> Bool {
    key.modifiers.isDisjoint(with: [.command, .control]) || moving.contains(key.code)
  }
}
