/// What a key on the keys row shows on its face.
public enum KeyRowFace: Equatable, Sendable {
  /// A word, where no symbol says it: "F1", or a shortcut's keys.
  case word(String)
  /// A shortcut too long for one line of a key: its modifiers over its key.
  case shortcut(modifiers: String, key: String)
  /// A system symbol, named, as ⌘'s or an arrow's.
  case symbol(String)
  /// Page Up's ⇞ or Page Down's ⇟, as a Mac prints them, which the row draws, as the system's font has neither.
  case pageArrow(up: Bool)
  /// The arrows' joystick: one key with a round well, a dot and four arrowheads, pressed by sliding.
  case arrows
  /// More's four squares, light.
  case more
}
