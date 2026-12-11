import EchoUI
import EchoWire

/// One of the person's own Mac shortcuts for the keys row: the id it is kept by, as names can repeat or be empty, its
/// name, the modifiers it holds, and its key, a named key such as an arrow, Delete or F5. Pure.
nonisolated struct RowShortcut: Equatable, Sendable, Identifiable {
  /// The id it is kept by.
  var id: String
  /// Its name as the person typed it; empty to name it after its keys.
  var name: String
  /// The modifiers it holds with its key: ⌃, ⌥, ⇧ and ⌘ only.
  var modifiers: Modifiers
  /// Its key (``RowShortcutRules/keys``).
  var key: KeyRowKey
}
