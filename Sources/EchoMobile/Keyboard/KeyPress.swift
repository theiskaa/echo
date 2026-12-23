/// A key press as a view taking the keys saw it, apart from UIKit, so what the stage does with it is tested without
/// UIKit: the key, its modifiers and characters as `UIKey` gives them, and its time on the system's clock.
nonisolated struct KeyPress: Equatable {
  /// The key's HID usage, as `UIKey.keyCode` gives it.
  let usage: Int
  /// The modifier flags, as `UIKey.modifierFlags` gives their bits.
  let flags: Int
  /// The characters with no modifier applied, as `UIKey.charactersIgnoringModifiers` gives them; UIKit names a key
  /// that types nothing to read, as "UIKeyInputEscape".
  let characters: String
  /// What it types with its modifiers, as `UIKey.characters` gives it, named as ``characters`` where that is nothing to
  /// read.
  var typed = ""
  /// When it went down, up or was cancelled, as `UIPress.timestamp` gives it: time since the device started.
  let time: Duration

  /// Whether iPadOS made the press an Escape: its characters are `UIKeyCommand.inputEscape`.
  var isEscape: Bool {
    characters == MobileKeyCharacters.escape
  }
}
