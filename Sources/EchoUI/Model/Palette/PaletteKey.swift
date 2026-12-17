/// A key pressed while the command palette has the keys, as its rule reads it: which key, what it types, the
/// modifiers held, and whether it is the system's repeat of a key held down.
struct PaletteKey: Equatable {
  /// Which key it is.
  enum Name: Equatable {
    case up
    case down
    case enter
    case escape
    case tab
    case delete
    /// Any other key, read by what it types.
    case other
  }

  /// Which key.
  var name: Name
  /// What it types.
  var characters = ""
  /// Whether ⌘ is held.
  var command = false
  /// Whether ⌃ or ⌥ is held.
  var controlOrOption = false
  /// Whether it is a repeat of a key held down, at the system's own delay and pace, rather than its press.
  var repeated = false
}
