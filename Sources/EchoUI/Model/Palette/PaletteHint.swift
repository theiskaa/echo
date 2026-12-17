/// A key that drives the command palette from a hardware keyboard, at its foot: what it does and the key, as a cap.
public struct PaletteHint: Equatable, Sendable, Hashable {
  /// What it does: "Run".
  public var word: String
  /// The key: "↩".
  public var keys: String

  /// Creates a hint.
  public init(word: String, keys: String) {
    self.word = word
    self.keys = keys
  }
}
