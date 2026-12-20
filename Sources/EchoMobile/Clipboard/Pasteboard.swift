import Foundation

/// The system's clipboard as Echo reads and writes text and pictures on it, and reads files: a seam, the general
/// pasteboard on iOS, and a test's own elsewhere.
nonisolated struct Pasteboard: Sendable {
  /// Its change count, which a copy changes, read without asking.
  var changeCount: @MainActor @Sendable () -> Int
  /// Whether the copy on it is marked private by its app, concealed or transient, read without asking.
  var isPrivate: @MainActor @Sendable () -> Bool
  /// Whether the copy on it has text, read without asking.
  var hasText: @MainActor @Sendable () -> Bool
  /// How many items the copy on it holds, read without asking: one copy of several things holds several, while one
  /// thing offered in several forms, as a link as text and as a URL, is one.
  var items: @MainActor @Sendable () -> Int
  /// Its text, if any: reading asks the person, unless it is read inside their own paste.
  var text: @MainActor @Sendable () -> String?
  /// Puts text on it.
  var put: @MainActor @Sendable (String) -> Void
  /// Whether the copy on it holds a picture, read without asking.
  var hasPicture: @MainActor @Sendable () -> Bool
  /// Puts a picture on it, as the PNG bytes given, which apps paste as a picture: whether it took it.
  var putPicture: @MainActor @Sendable (Data) -> Bool
  /// Whether Echo may write it now: while one of its scenes is on screen, beside another app or not, and the device's
  /// data is open; always, unless said.
  var writable: @MainActor @Sendable () -> Bool = { true }
  /// The types of each item of the copy on it, best first, read without asking; none unless said.
  var types: @MainActor @Sendable () -> [[String]] = { [] }
  /// The picture on it as PNG bytes, if any: reading asks the person, unless it is read inside their own paste; none
  /// unless said.
  var picture: @MainActor @Sendable () -> Data? = { nil }
  /// The items of the copy on it, whose files can be copied: reading asks the person, unless it is read inside their
  /// own paste; none unless said.
  var handed: @MainActor @Sendable () -> [HandedItem] = { [] }
}
