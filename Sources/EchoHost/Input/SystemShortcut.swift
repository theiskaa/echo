import EchoWire

/// A system action's shortcut: a key, and exactly the modifiers that go with it, fn among them, as macOS lists its own.
struct SystemShortcut: Hashable {
  /// The key's code, as macOS numbers keys.
  let code: UInt16
  /// The modifiers.
  let modifiers: Modifiers
}
