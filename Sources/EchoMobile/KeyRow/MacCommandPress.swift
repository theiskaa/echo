import EchoWire

/// One of the Mac's commands as it goes: the row's modifiers moved to the command's own, its letter typed with them as
/// the Mac's layout types it, so ⌘ and "z" undo whatever the layout, and the modifiers moved back to the row's after.
/// A command with no letter, as Switch App, has its key among the first keys. Pure.
nonisolated struct MacCommandPress: Equatable {
  /// The keys before the letter.
  var before: [Key]
  /// The letter, typed while the command's modifiers are down; nil for none.
  var letter: String?
  /// The keys after it.
  var after: [Key]
}
