import Synchronization
import Testing

/// A clock that moves only when a test advances it. It knows each sleeper's deadline and how long it asked to sleep,
/// so a test waits for the very wait it moves, rather than for a number of sleepers any other wait would change.
public final class ManualClock: Clock, Sendable {
  /// A moment on the clock.
  public struct Instant: InstantProtocol {
    package let offset: Duration

    package init(offset: Duration) {
      self.offset = offset
    }

    /// The moment `duration` later.
    public func advanced(by duration: Duration) -> Instant {
      Instant(offset: offset + duration)
    }

    /// The time from this moment to `other`.
    public func duration(to other: Instant) -> Duration {
      other.offset - offset
    }

    /// Whether `left` comes first.
    public static func < (left: Instant, right: Instant) -> Bool {
      left.offset < right.offset
    }
  }

  private struct Sleeper {
    let until: Instant
    let asked: Duration
    let wake: CheckedContinuation<Void, any Error>
  }

  // A test waiting for the sleepers to hold a condition, asked again at each change to them.
  private struct Watcher {
    let holds: @Sendable (_ sleepers: [(until: Instant, asked: Duration)]) -> Bool
    let go: CheckedContinuation<Bool, Never>
  }

  private struct State {
    var now = Instant(offset: .zero)
    var sleepers: [Int: Sleeper] = [:]
    var watchers: [Int: Watcher] = [:]
    var next = 0

    // Takes the watchers whose condition now holds, to be let go outside the lock.
    mutating func held() -> [CheckedContinuation<Bool, Never>] {
      let asleep = sleepers.values.map { (until: $0.until, asked: $0.asked) }
      let ready = watchers.filter { $0.value.holds(asleep) }
      for id in ready.keys {
        watchers.removeValue(forKey: id)
      }
      return ready.values.map(\.go)
    }
  }

  private let state = Mutex(State())

  /// A clock at zero.
  public init() {}

  /// A pause on a clock of its own that nobody moves: a deadline that never comes, without the real clock. It ends
  /// only when its task is cancelled, and no two pauses share a clock.
  public static let never: @Sendable (Duration) async throws -> Void = { duration in
    let clock = ManualClock()
    try await clock.sleep(for: duration)
  }

  /// The current moment.
  public var now: Instant {
    state.withLock { $0.now }
  }

  /// Exact: the clock only moves when told.
  public var minimumResolution: Duration {
    .zero
  }

  /// How many tasks sleep on it now.
  public var sleeping: Int {
    state.withLock { $0.sleepers.count }
  }

  /// Whether a task sleeps on it now until `deadline`: none once every such sleeper woke or was cancelled.
  ///
  /// - Parameter deadline: The moment.
  /// - Returns: Whether one does.
  public func sleeps(until deadline: Instant) -> Bool {
    state.withLock { state in
      state.sleepers.values.contains { $0.until == deadline }
    }
  }

  /// Waits until the clock is advanced to `deadline`, or the task is cancelled.
  public func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    let id = state.withLock { state in
      defer { state.next += 1 }
      return state.next
    }
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (wake: CheckedContinuation<Void, any Error>) in
        let (now, held) = state.withLock { state in
          guard deadline > state.now, !Task.isCancelled else {
            return (true, [CheckedContinuation<Bool, Never>]())
          }
          state.sleepers[id] = Sleeper(until: deadline, asked: state.now.duration(to: deadline), wake: wake)
          return (false, state.held())
        }
        for go in held {
          go.resume(returning: true)
        }
        if now {
          Task.isCancelled ? wake.resume(throwing: CancellationError()) : wake.resume()
        }
      }
    } onCancel: {
      let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
      sleeper?.wake.resume(throwing: CancellationError())
    }
  }

  /// Moves the clock on, waking every sleeper whose time has come.
  public func advance(by duration: Duration) {
    let due = state.withLock { state in
      state.now = state.now.advanced(by: duration)
      let now = state.now
      let due = state.sleepers.filter { $0.value.until <= now }
      for id in due.keys {
        state.sleepers.removeValue(forKey: id)
      }
      return due.values.map(\.wake)
    }
    for wake in due {
      wake.resume()
    }
  }

  /// Waits until a task sleeps on the clock: at once when one already does.
  ///
  /// - Parameter sourceLocation: Where the test waited.
  public func untilSleeping(sourceLocation: SourceLocation = #_sourceLocation) async {
    await until(sourceLocation: sourceLocation) { !$0.isEmpty }
  }

  /// Waits until a task sleeps for each of these lengths, as asked when it began, a length named twice being two
  /// tasks: at once when they already do.
  ///
  /// - Parameters:
  ///   - durations: How long each sleeper waited for asked to sleep.
  ///   - sourceLocation: Where the test waited.
  public func until(asleep durations: Duration..., sourceLocation: SourceLocation = #_sourceLocation) async {
    await until(asleep: durations, sourceLocation: sourceLocation)
  }

  /// Waits until a task sleeps for each of these lengths, as asked when it began, a length named twice being two
  /// tasks: at once when they already do.
  ///
  /// - Parameters:
  ///   - durations: How long each sleeper waited for asked to sleep.
  ///   - sourceLocation: Where the test waited.
  public func until(asleep durations: [Duration], sourceLocation: SourceLocation = #_sourceLocation) async {
    await until(sourceLocation: sourceLocation) { sleepers in
      Self.covers(sleepers.map(\.asked), durations)
    }
  }

  /// Waits until a task sleeps until each of these moments, a moment named twice being two tasks: at once when they
  /// already do.
  ///
  /// - Parameters:
  ///   - deadlines: The moment each sleeper waited for wakes.
  ///   - sourceLocation: Where the test waited.
  public func until(asleepUntil deadlines: Instant..., sourceLocation: SourceLocation = #_sourceLocation) async {
    await until(sourceLocation: sourceLocation) { sleepers in
      Self.covers(sleepers.map(\.until), deadlines)
    }
  }

  // Whether every value wanted is among those there, each as many times as it is wanted.
  private static func covers<Value: Hashable>(_ there: [Value], _ wanted: [Value]) -> Bool {
    var left = Dictionary(there.map { ($0, 1) }, uniquingKeysWith: +)
    for value in wanted {
      guard let count = left[value], count > 0 else {
        return false
      }
      left[value] = count - 1
    }
    return true
  }

  // Waits until the sleepers make the condition hold. It takes no turns while it waits: one that never comes holds
  // its test until the suite's time limit cancels it, which ends the wait and fails the test where it waited.
  private func until(
    sourceLocation: SourceLocation,
    _ holds: @escaping @Sendable (_ sleepers: [(until: Instant, asked: Duration)]) -> Bool
  ) async {
    let id = state.withLock { state in
      defer { state.next += 1 }
      return state.next
    }
    let held = await withTaskCancellationHandler {
      await withCheckedContinuation { (go: CheckedContinuation<Bool, Never>) in
        let (cancelled, held) = state.withLock { state in
          guard !Task.isCancelled else {
            return (true, [CheckedContinuation<Bool, Never>]())
          }
          state.watchers[id] = Watcher(holds: holds, go: go)
          return (false, state.held())
        }
        if cancelled {
          go.resume(returning: false)
        }
        for go in held {
          go.resume(returning: true)
        }
      }
    } onCancel: {
      let watcher = state.withLock { $0.watchers.removeValue(forKey: id) }
      watcher?.go.resume(returning: false)
    }
    if !held {
      Issue.record("the sleep the test waited for never began", sourceLocation: sourceLocation)
    }
  }
}
