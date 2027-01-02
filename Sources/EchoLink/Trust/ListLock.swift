import Darwin
import Foundation

/// One change to the saved list of paired Macs at a time across every copy of Echo running as this person, as during
/// Reopen, so each reads the list the last saved before changing it and no change is written over. Held only for a
/// read and a save of the list, and let go by the system if Echo ends while holding it. Older builds of Echo don't
/// take it. A copy's own changes take their turns first, so only one of them at a time waits for another copy, and
/// the wait a change is allowed is never spent on changes of its own copy queued before it, however many and however
/// slow a busy Mac makes them.
public struct ListLock: Sendable {
  /// How long a change waits for another copy to let go before it is refused, as one stopped in a debugger or behind
  /// a Keychain prompt may not for a while.
  public static let patience = Duration.seconds(2)
  private static let between = Duration.milliseconds(10)
  // How long the lock lies free between two changes queued here, so another copy polling for it, every ``between``,
  // gets its turn rather than waiting out its patience behind the queue. One that found no queue takes it at once, as
  // a Mac let in reads the list twice and would wait for no one.
  private static let handover = between * 3

  private let url: URL?
  private let turns = ListTurns()
  private let patience: Duration
  private let pause: @Sendable (Duration) async throws -> Void
  private let elapsed: @Sendable () -> Duration

  /// A lock on the file at `url`, made the first time it is taken, its wait counted on the system's clock.
  ///
  /// - Parameters:
  ///   - url: The lock file; nil for none, as for a list only a test reads.
  ///   - patience: How long to wait for it.
  public init(_ url: URL?, patience: Duration = ListLock.patience) {
    self.init(url, patience: patience, clock: ContinuousClock())
  }

  /// A lock on the file at `url`, made the first time it is taken.
  ///
  /// - Parameters:
  ///   - url: The lock file; nil for none, as for a list only a test reads.
  ///   - patience: How long to wait for it.
  ///   - clock: The clock the wait is counted on.
  public init(_ url: URL?, patience: Duration = ListLock.patience, clock: some Clock<Duration>) {
    self.url = url
    self.patience = patience
    pause = { try await clock.sleep(for: $0) }
    elapsed = clock.elapsed()
  }

  /// Runs `body` holding the lock, once this copy's changes before it are done, waiting while another copy holds it,
  /// for `patience` at most.
  ///
  /// - Parameter body: The read and save, told whether it may save: false once the wait ran out, or when the lock file
  ///   can't be opened or taken for any reason but another copy holding it, so it only reads: two copies saving
  ///   unlocked could each pass the serial's check and write over the other's change, a Forget among them. Without a
  ///   lock file at all, as for a list only a test reads, it may.
  /// - Returns: What `body` returns.
  /// - Throws: What `body` throws.
  func holding<Value, Failure: Error>(_ body: (_ held: Bool) throws(Failure) -> Value) async throws(Failure) -> Value {
    guard url != nil else {
      return try body(true)
    }
    let left = await turns.take()
    guard let descriptor = open() else {
      turns.leave(at: elapsed())
      return try body(false)
    }
    defer {
      close(descriptor)
      turns.leave(at: elapsed())
    }
    if let left, elapsed() - left < Self.handover {
      try? await pause(Self.handover - (elapsed() - left))
    }
    let deadline = elapsed() + patience
    var held = take(descriptor)
    // A cancelled task stops waiting at once: its sleep would no longer pause.
    while held == nil, elapsed() < deadline, !Task.isCancelled {
      try? await pause(Self.between)
      held = take(descriptor)
    }
    if held == nil {
      Log.trust.error("The paired list's lock wasn't let go in time; only reading it")
    }
    return try body(held ?? false)
  }

  /// Runs `body` holding the lock if no other copy holds it now, as a launch, which can't wait, reads the list.
  ///
  /// - Parameter body: The read, told whether it may save.
  /// - Returns: What `body` returns.
  func holdingIfFree<Value>(_ body: (_ held: Bool) -> Value) -> Value {
    guard url != nil else {
      return body(true)
    }
    guard let descriptor = open() else {
      return body(false)
    }
    defer { close(descriptor) }
    return body(take(descriptor) ?? false)
  }

  // The lock file, opened; nil without one, logged when it can't be opened.
  private func open() -> Int32? {
    guard let url else {
      return nil
    }
    // Unsafe: open reads the path only during the call; the descriptor is closed by the caller.
    let descriptor = unsafe Darwin.open(url.path, O_RDWR | O_CREAT | O_CLOEXEC, S_IRUSR | S_IWUSR)
    guard descriptor >= 0 else {
      Log.trust.error("The paired list's lock couldn't be opened: \(errno, privacy: .public)")
      return nil
    }
    return descriptor
  }

  // Takes the lock if it is free: true once taken, nil while another copy holds it, false on any other failure, which
  // only reads, as a lock file that can't be opened does. The system lets it go as the descriptor closes.
  private func take(_ descriptor: Int32) -> Bool? {
    guard flock(descriptor, LOCK_EX | LOCK_NB) != 0 else {
      return true
    }
    let failure = errno
    guard failure != EWOULDBLOCK, failure != EINTR else {
      return nil
    }
    Log.trust.error("The paired list's lock couldn't be taken: \(failure, privacy: .public)")
    return false
  }
}
