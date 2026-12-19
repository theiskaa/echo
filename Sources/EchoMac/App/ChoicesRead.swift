/// How the person's saved choices were read at launch.
enum ChoicesRead {
  /// As they were kept, or none were saved yet.
  case read
  /// The user defaults gave back nothing, so they were taken from the file macOS keeps them in.
  case fromFile([String: Any])
  /// The user defaults gave back nothing and the file couldn't be read: every choice reads as a first launch's.
  case unreadable
}
