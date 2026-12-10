/// The system's clipboard as Echo reads and writes text on it: a seam, the general pasteboard on iOS, and a test's own
/// elsewhere.
nonisolated struct Pasteboard: Sendable {
  /// Its change count, which a copy changes, read without asking.
  var changeCount: @MainActor @Sendable () -> Int
  /// Whether the copy on it is marked private by its app, concealed or transient, read without asking.
  var isPrivate: @MainActor @Sendable () -> Bool
  /// Whether the copy on it has text, read without asking.
  var hasText: @MainActor @Sendable () -> Bool
  /// Its text, if any: reading asks the person, unless it is read inside their own paste.
  var text: @MainActor @Sendable () -> String?
  /// Puts text on it.
  var put: @MainActor @Sendable (String) -> Void
}
