import EchoModel
import EchoWire

/// One of the person's own shortcuts while its form is open: the shortcut it edits, or a new one, as it stands. Pure.
package struct ShortcutDraft: Equatable, Sendable {
  /// The id it is kept by: the edited shortcut's, or a new one's.
  package var id: String
  /// Whether it is a new shortcut, not yet kept.
  package var isNew: Bool
  /// Its name as typed.
  package var name = ""
  /// Its modifiers.
  package var modifiers: Modifiers = []
  /// Its key; nil until one is picked.
  package var key: KeyRowKey?

  /// A draft of a shortcut already kept.
  ///
  /// - Parameter shortcut: The shortcut.
  package init(editing shortcut: RowShortcut) {
    id = shortcut.id
    isNew = false
    name = shortcut.name
    modifiers = shortcut.modifiers
    key = shortcut.key
  }

  /// A draft of a new shortcut.
  ///
  /// - Parameter id: The id it will be kept by.
  package init(new id: String) {
    self.id = id
    isNew = true
  }

  /// The shortcut as written, which may be one that can't be kept; nil until it has a key.
  package var written: RowShortcut? {
    key.map { RowShortcut(id: id, name: name, modifiers: modifiers, key: $0) }
  }

  /// The shortcut it makes; nil until it has a key one can hold, with modifiers that can be kept.
  package var shortcut: RowShortcut? {
    written.flatMap { RowShortcutRules.isValid($0) ? $0 : nil }
  }
}
