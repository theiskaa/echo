import EchoWire

/// One of macOS's own system-wide shortcuts, as `CopySymbolicHotKeys` lists it: its key, its modifiers, fn among them,
/// and whether it is on. The list says nothing of which shortcut it is.
public struct SymbolicHotKey: Equatable, Sendable {
  /// The key's code; nil for a shortcut with no key.
  public let code: UInt16?
  /// The modifiers.
  public let modifiers: Modifiers
  /// Whether it is on.
  public let enabled: Bool

  /// A shortcut as listed.
  ///
  /// - Parameters:
  ///   - code: The key's code; nil for none.
  ///   - modifiers: The modifiers.
  ///   - enabled: Whether it is on.
  public init(code: UInt16?, modifiers: Modifiers, enabled: Bool) {
    self.code = code
    self.modifiers = modifiers
    self.enabled = enabled
  }
}
