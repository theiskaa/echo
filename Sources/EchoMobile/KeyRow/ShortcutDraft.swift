import EchoUI
import EchoWire

/// One of the person's own shortcuts while its form is open: the shortcut it edits, or a new one, as it stands. Pure.
nonisolated struct ShortcutDraft: Equatable, Sendable {
  /// The id it is kept by: the edited shortcut's, or a new one's.
  var id: String
  /// Whether it is a new shortcut, not yet kept.
  var isNew: Bool
  /// Its name as typed.
  var name = ""
  /// Its modifiers.
  var modifiers: Modifiers = []
  /// Its key; nil until one is picked.
  var key: KeyRowKey?

  /// A draft of a shortcut already kept.
  ///
  /// - Parameter shortcut: The shortcut.
  init(editing shortcut: RowShortcut) {
    id = shortcut.id
    isNew = false
    name = shortcut.name
    modifiers = shortcut.modifiers
    key = shortcut.key
  }

  /// A draft of a new shortcut.
  ///
  /// - Parameter id: The id it will be kept by.
  init(new id: String) {
    self.id = id
    isNew = true
  }

  /// The shortcut it makes; nil until it has a key one can hold.
  var shortcut: RowShortcut? {
    guard let key else {
      return nil
    }
    let shortcut = RowShortcut(id: id, name: name, modifiers: modifiers, key: key)
    return RowShortcutRules.isValid(shortcut) ? shortcut : nil
  }
}
