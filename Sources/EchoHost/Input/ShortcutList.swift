/// macOS's own system-wide shortcuts, which a system action's is judged against: a seam, live through
/// ``SymbolicHotKeys`` and faked in tests.
struct ShortcutList: Sendable {
  /// Every shortcut macOS lists, on or off, read afresh; nil when the list can't be read.
  var read: @Sendable () async -> [SymbolicHotKey]?
}
