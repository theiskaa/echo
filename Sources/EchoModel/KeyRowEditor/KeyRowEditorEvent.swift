import CoreGraphics
import Foundation

/// What the person does in Customize Keys.
public enum KeyRowEditorEvent: Equatable, Sendable {
  /// Moves a placed key to the end of another part, or adds a key in no part there.
  case place(KeyRowKey, KeyRowPart)
  /// Drags keys of a part to a new place in it.
  case reorder(KeyRowPart, IndexSet, Int)
  /// Moves a key one place up or down its part, as VoiceOver's actions do.
  case step(KeyRowKey, Int)
  /// Takes a key off the row, back to Add Keys.
  case remove(KeyRowKey)
  /// Shows or hides the arrows.
  case arrows(Bool)
  /// Puts one of the Mac's commands on the panel shown while ⌘ is held, or takes it off.
  case command(MacCommand, Bool)
  /// Puts the row back as it was by default, the person's shortcuts kept under Add Keys.
  case reset
  /// Opens the form for a new shortcut of the person's own.
  case newShortcut
  /// Opens the form for one of the person's shortcuts, by its key.
  case editShortcut(KeyRowKey)
}
