/// The control shortcut's recording in Settings, wherever it is recorded: whether it waits for a shortcut, and what the
/// last key typed did while it waits. Each device's recorder reads the keys its own way and hands each key typed here
/// (``ShortcutTyped``). Pure.
package struct ShortcutRecording: Equatable, Sendable {
  /// Whether it waits for a shortcut.
  package private(set) var isRecording = false
  /// What the last key typed while it waits did, when it waits on.
  package private(set) var last: ShortcutTyped?

  /// Not recording.
  package init() {}

  /// Starts waiting for a shortcut.
  package mutating func start() {
    isRecording = true
  }

  /// Stops waiting, forgetting what the last key did.
  package mutating func stop() {
    isRecording = false
    last = nil
  }

  /// A key was typed while it waits: Esc alone stops, a key refused or typing nothing is noted and it waits on, and a
  /// shortcut that can take control stops it, to be kept.
  ///
  /// - Parameter outcome: What the key does.
  /// - Returns: The shortcut to keep, if it was one.
  package mutating func typed(_ outcome: ShortcutTyped) -> ControlShortcut? {
    switch outcome {
    case .stop:
      stop()
      return nil
    case .typesNothing, .refused:
      last = outcome
      return nil
    case .kept(let shortcut):
      stop()
      return shortcut
    }
  }
}
