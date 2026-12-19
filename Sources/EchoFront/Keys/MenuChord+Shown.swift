extension MenuChord {
  /// The chord as a menu writes it: "⌘,", "⌃⌘K".
  package var shown: String {
    KeyCharacters.symbols(modifiers) + KeyCharacters.name(character, keyCode: .zero)
  }
}
