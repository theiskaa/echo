/// What the person does in Customize Keys.
public enum KeyRowEditorEvent: Equatable, Sendable {
  /// Moves a key into a part, before the key of it given, or to its end: within its own part, from another, or from the
  /// keys to add. A part with no room for it leaves it where it stands.
  case move(KeyRowKey, to: KeyRowPart, before: KeyRowKey?)
  /// Moves a key one place up or down its part, as VoiceOver's actions do.
  case step(KeyRowKey, Int)
  /// Takes a key off the row, back to Add; Actions goes back to the left card, where it stays.
  case remove(KeyRowKey)
  /// Shows or hides the arrows.
  case arrows(Bool)
  /// Puts one of the Mac's commands on the panel shown while ⌘ is held, or takes it off.
  case command(MacCommand, Bool)
  /// Puts the row back as it was by default, the person's shortcuts kept under Add.
  case reset
  /// Opens the form for a new shortcut of the person's own.
  case newShortcut
  /// Opens the form for one of the person's shortcuts, by its key.
  case editShortcut(KeyRowKey)
}
