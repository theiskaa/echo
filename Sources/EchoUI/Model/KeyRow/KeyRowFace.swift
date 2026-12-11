/// What a key on the keys row shows on its face.
public enum KeyRowFace: Equatable, Sendable {
  /// A word, as a Mac's keyboard prints it: "esc", "tab", "F1", "page down".
  case word(String)
  /// A glyph, as ⌘ or ⌦.
  case glyph(String)
  /// A system symbol, named, as an arrow's.
  case symbol(String)
  /// The arrows' joystick: one key with a ring, a dot and four arrowheads, pressed by sliding.
  case arrows
}
