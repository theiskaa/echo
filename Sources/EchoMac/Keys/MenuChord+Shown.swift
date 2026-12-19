import EchoFront

nonisolated extension MenuChord {
  /// The chord as a menu writes it: "⌘," or "⌃⌘S".
  var shown: String {
    KeyCharacters.symbols(modifiers) + key.uppercased()
  }
}
