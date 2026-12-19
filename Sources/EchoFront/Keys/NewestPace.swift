import EchoWire
import Synchronization

/// The newest pace the shared Mac said, waiting for the main actor: however many come before it gets round to them,
/// one waits, and only the newest is used. A class, as its `Mutex` can't be copied.
final class NewestPace: Sendable {
  private let waiting = Mutex<KeyRepeatPace?>(nil)

  /// Keeps `pace` in place of any that waits.
  ///
  /// - Parameter pace: The pace.
  /// - Returns: Whether none waited, so the main actor is to be told.
  func put(_ pace: KeyRepeatPace) -> Bool {
    waiting.withLock { waiting in
      defer { waiting = pace }
      return waiting == nil
    }
  }

  /// The pace that waits, which no longer does.
  ///
  /// - Returns: The pace; nil when none waits.
  func take() -> KeyRepeatPace? {
    waiting.withLock { waiting in
      defer { waiting = nil }
      return waiting
    }
  }
}
