/// What the person does in the form for one of their own shortcuts on the keys row.
public enum ShortcutEditorEvent: Equatable, Sendable {
  /// Types its name.
  case name(String)
  /// Turns a modifier on or off, by its place in the form, from ⌃.
  case modifier(Int, Bool)
  /// Picks its key, by its place in the menu.
  case key(Int)
  /// Keeps it and goes back.
  case save
  /// Goes back without keeping it.
  case cancel
  /// Deletes it, off the row too, and goes back.
  case delete
}
