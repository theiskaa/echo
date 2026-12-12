import EchoWire
import Synchronization

/// The input waiting to go to the shared Mac, in order, as ``InputQueue`` keeps it, so a stalled link never replays a
/// trail of old pointer positions. A class, as its `Mutex` can't be copied.
final class InputOutbox: Sendable {
  private typealias Reader = CheckedContinuation<InputMessage?, Never>

  private let queue = Mutex(InputQueue<Reader>())

  /// Queues a message.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - isRepeat: Whether it is a held key's repeat, which a newer repeat or the key's up replaces while it waits.
  func put(_ message: InputMessage, isRepeat: Bool = false) {
    let reader = queue.withLock { $0.put(message, isRepeat: isRepeat) }
    reader?.resume(returning: message)
  }

  /// Drops whatever waits and queues `message` alone, so it goes before anything put after it.
  func replaceWaiting(with message: InputMessage) {
    let reader = queue.withLock { $0.replaceWaiting(with: message) }
    reader?.resume(returning: message)
  }

  /// The next message, or nil once closed or cancelled.
  func next() async -> InputMessage? {
    await withTaskCancellationHandler {
      await withCheckedContinuation { (reader: Reader) in
        switch queue.withLock({ $0.read(as: reader, cancelled: Task.isCancelled) }) {
        case .message(let message):
          reader.resume(returning: message)
        case .closed:
          reader.resume(returning: nil)
        case .wait:
          break
        }
      }
    } onCancel: {
      close()
    }
  }

  /// Ends the outbox; a waiting ``next()`` returns nil.
  func close() {
    let reader = queue.withLock { $0.close() }
    reader?.resume(returning: nil)
  }
}
