import EchoModel
import EchoWire

/// One of the person's own Mac shortcuts for the keys row: the id it is kept by, as names can repeat or be empty, its
/// name, the modifiers it holds, and its key, a named key such as an arrow, Delete or F5. Pure.
package struct RowShortcut: Equatable, Sendable, Identifiable {
  /// The id it is kept by.
  package var id: String
  /// Its name as the person typed it; empty to name it after its keys.
  package var name: String
  /// The modifiers it holds with its key: ⌃, ⌥, ⇧ and ⌘ only.
  package var modifiers: Modifiers
  /// Its key (``RowShortcutRules/keys``).
  package var key: KeyRowKey

  /// Creates a shortcut.
  ///
  /// - Parameters:
  ///   - id: The id it is kept by.
  ///   - name: Its name as the person typed it.
  ///   - modifiers: The modifiers it holds.
  ///   - key: Its key.
  package init(id: String, name: String, modifiers: Modifiers, key: KeyRowKey) {
    self.id = id
    self.name = name
    self.modifiers = modifiers
    self.key = key
  }
}
