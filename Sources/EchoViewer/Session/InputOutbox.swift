import EchoLink
import EchoWire
import Synchronization

/// The input waiting to go to the shared Mac, in order, as ``InputQueue`` keeps it, so a stalled link never replays a
/// trail of old pointer positions, with the pointer's moves paced to the screen's refresh as ``MovePacing`` says: a
/// move that waits for its refresh is put once the refresh comes, by a wake of the outbox's own. A class, as its
/// `Mutex` can't be copied.
final class InputOutbox: Sendable {
  private typealias Reader = CheckedContinuation<InputMessage?, Never>

  // The queue and the pacing as one, so what is put keeps its order, with the wake set for a move held, if one is.
  private struct Lane {
    var queue = InputQueue<Reader>()
    var pacing = MovePacing()
    var wake: Task<Void, Never>?
  }

  // A message the queue handed to the reader waiting for it, which is woken with it once the lock is let go.
  private struct Handed {
    let reader: Reader
    let message: InputMessage

    func resume() {
      reader.resume(returning: message)
    }
  }

  private let lane = Mutex(Lane())
  // The time since the outbox began, and a sleep until a time counted from then, both on its clock.
  private let elapsed: @Sendable () -> Duration
  private let waitUntil: @Sendable (Duration) async throws -> Void

  /// Creates the outbox.
  ///
  /// - Parameter clock: What a move waiting for its refresh waits on; the continuous clock unless said.
  init(clock: any Clock<Duration> = ContinuousClock()) {
    (elapsed, waitUntil) = Self.timing(on: clock)
  }

  /// Whether a reader waits in ``next()``.
  var reads: Bool {
    lane.withLock { $0.queue.reads }
  }

  /// Queues a message: a move as its pacing says, anything else after the move waiting, if one does.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - isRepeat: Whether it is a held key's repeat, which a newer repeat or the key's up replaces while it waits.
  func put(_ message: InputMessage, isRepeat: Bool = false) {
    let now = elapsed()
    let handed = lane.withLock { lane -> Handed? in
      if case .pointer = message {
        // A move held for its refresh is newer than any in the queue, so a move replaces one there only with none held.
        if !lane.pacing.holds, lane.queue.replacesMove(with: message) {
          lane.pacing.replaced(at: now)
          return nil
        }
        switch lane.pacing.moved(message, at: now) {
        case .goes:
          return Self.put(message, in: &lane)
        case .waits(let until):
          if lane.wake == nil {
            lane.wake = wake(at: until)
          }
          return nil
        }
      }
      let move = lane.pacing.before(message, at: now)
      let first = move.flatMap { Self.put($0, in: &lane) }
      let then = Self.put(message, in: &lane, isRepeat: isRepeat)
      return first ?? then
    }
    handed?.resume()
  }

  /// The pointer's motion ended, as a finger lifted: the move waiting for its refresh goes now.
  func flush() {
    let now = elapsed()
    let handed = lane.withLock { lane in
      lane.pacing.flush(at: now)
        .flatMap { Self.put($0, in: &lane) }
    }
    handed?.resume()
  }

  /// Drops whatever waits, a move waiting for its refresh too, and queues `message` alone, so it goes before anything
  /// put after it.
  func replaceWaiting(with message: InputMessage) {
    let reader = lane.withLock { lane in
      lane.pacing.dropped()
      return lane.queue.replaceWaiting(with: message)
    }
    reader?.resume(returning: message)
  }

  /// The next message, or nil once closed or cancelled.
  func next() async -> InputMessage? {
    await withTaskCancellationHandler {
      await withCheckedContinuation { (reader: Reader) in
        switch lane.withLock({ $0.queue.read(as: reader, cancelled: Task.isCancelled) }) {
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
    let reader = lane.withLock { lane in
      lane.pacing.dropped()
      lane.wake?.cancel()
      lane.wake = nil
      return lane.queue.close()
    }
    reader?.resume(returning: nil)
  }

  // Puts `message` in the queue, handing it to the reader waiting for it, if one is.
  private static func put(_ message: InputMessage, in lane: inout Lane, isRepeat: Bool = false) -> Handed? {
    lane.queue.put(message, isRepeat: isRepeat)
      .map { Handed(reader: $0, message: message) }
  }

  // The time since now on `clock`, and a sleep until a time counted from now, so a wake set late never sleeps past it.
  private static func timing<C: Clock<Duration>>(
    on clock: C
  ) -> (@Sendable () -> Duration, @Sendable (Duration) async throws -> Void) {
    let start = clock.now
    return (
      { start.duration(to: clock.now) },
      { try await clock.sleep(until: start.advanced(by: $0), tolerance: nil) }
    )
  }

  // A wake at `time` that puts the move held for its refresh. Made under the lock, so the lane always holds the one
  // set, which closing cancels.
  private func wake(at time: Duration) -> Task<Void, Never> {
    // Unstructured: one wake at a time, set as a move first waits; it puts the move once its refresh comes, and sets
    // itself again while one still waits.
    Task { [weak self, waitUntil] in
      guard (try? await waitUntil(time)) != nil else {
        return
      }
      self?.woke()
    }
  }

  private func woke() {
    let now = elapsed()
    let handed = lane.withLock { lane -> Handed? in
      let (move, next) = lane.pacing.woke(at: now)
      lane.wake = next.map { wake(at: $0) }
      return move.flatMap { Self.put($0, in: &lane) }
    }
    handed?.resume()
  }
}
