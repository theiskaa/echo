/// What a key on the keys row shows on its face.
public enum KeyRowFace: Equatable, Sendable {
  /// A word, as a Mac's keyboard prints it: "esc", "tab", "F1".
  case word(String)
  /// A glyph, as ⌘ or ⌦.
  case glyph(String)
  /// A system symbol, named, as an arrow's.
  case symbol(String)
  /// Page Up's ⇞ or Page Down's ⇟, as a Mac prints them, which the row draws, as the system's font has neither.
  case pageArrow(up: Bool)
  /// The arrows' joystick: one key with a ring, a dot and four arrowheads, pressed by sliding.
  case arrows
  /// More's ellipsis, light, as the joystick beside it is.
  case more
}
