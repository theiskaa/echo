import Synchronization

/// Whether a session's input is posted now: set once a second by the session's Accessibility check, read for every
/// event without asking macOS again, shut until the session it replaced has let go of everything, withdrawn for good
/// when the session is ended from this Mac, and closed for good as the session's tasks end. It also follows the lock,
/// for files dropped. What it lets through is posted under its lock, and so is the let go as Accessibility shuts it,
/// so no key goes down after that let go. A class, as its `Mutex` can't be copied.
final class InputGate: Sendable {
  // Internal, not private, so a test can see that posting holds it.
  let state: Mutex<(allowed: Bool, withdrawn: Bool, locked: Bool, waiting: Bool, closed: Bool, stops: Int)>
  // Told once each time input stops being taken, by their tokens, as a fetch waiting on the viewer is.
  private let stopping = Mutex<(next: Int, told: [Int: @Sendable () -> Void])>((0, [:]))

  /// Creates the gate.
  ///
  /// - Parameters:
  ///   - allowed: Whether input is posted to begin with.
  ///   - waiting: Whether it stays shut until ``open()``, as while the session replaced lets go.
  init(_ allowed: Bool, waiting: Bool = false) {
    state = Mutex((allowed, false, false, waiting, false, 0))
  }

  /// How many times input stopped being taken, by losing control, the lock or the end from here: a press noted before
  /// the last stop is no longer the viewer's.
  var stops: Int {
    state.withLock { $0.stops }
  }

  /// The session replaced has let go of everything: input may be posted from now, unless the gate was closed first.
  func open() {
    state.withLock { $0.waiting = false }
  }

  /// Closes it as the session's tasks end: nothing more is posted, as a key read late must not go after the let go.
  /// Unlike ``withdraw()`` it is no stop: a transfer the link cut is kept to be taken up again, not cancelled.
  func close() {
    state.withLock { $0.closed = true }
  }

  /// Whether the screen is locked.
  var isLocked: Bool {
    state.withLock { $0.locked }
  }

  /// The screen locked or unlocked.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    let stopped = state.withLock { state in
      let stopped = locked && !state.locked
      state.stops += stopped ? 1 : 0
      state.locked = locked
      return stopped
    }
    told(if: stopped)
  }

  /// Whether input is posted.
  var isAllowed: Bool {
    state.withLock { $0.allowed && !$0.withdrawn && !$0.waiting }
  }

  /// Whether the viewer may control this Mac, whether or not input waits on the session replaced: what it may take
  /// up again, as a transfer the link cut, goes on while that session lets go.
  var mayControl: Bool {
    state.withLock { $0.allowed && !$0.withdrawn }
  }

  /// Whether what input brings may still change this Mac, as a paste going on the clipboard: only while input is
  /// posted and the gate wasn't closed as the session's tasks end.
  var isOpen: Bool {
    state.withLock { $0.allowed && !$0.withdrawn && !$0.waiting && !$0.closed }
  }

  /// Changes it; once withdrawn, input stays shut whatever is set.
  ///
  /// - Parameters:
  ///   - allowed: Whether input is posted.
  ///   - letGo: Lets go of everything posted, run as it goes from allowed to not, before any input after it.
  func set(_ allowed: Bool, letGo: () -> Void = {}) {
    let stopped = state.withLock { state in
      let stopping = !allowed && state.allowed
      state.stops += stopping ? 1 : 0
      state.allowed = allowed
      if stopping {
        letGo()
      }
      return stopping
    }
    told(if: stopped)
  }

  /// Posts input only while it is posted, under the gate's lock, so it never lands after the let go that shut it.
  ///
  /// - Parameter post: Posts it, and says whether it did.
  /// - Returns: The ``stops`` as it went, so what it asks for stops at any stop after; nil while shut, or when `post`
  ///   held it back.
  func admit(_ post: () -> Bool) -> Int? {
    state.withLock { state in
      guard state.allowed, !state.withdrawn, !state.waiting, !state.closed, post() else {
        return nil
      }
      return state.stops
    }
  }

  /// Whether what was offered, or is being sent, since input had stopped `stops` times still goes, as
  /// ``OfferGate/goes(since:stops:mayControl:locked:)`` says.
  ///
  /// - Parameter stops: ``stops`` as it was offered.
  /// - Returns: Whether it goes.
  func offerGoes(since stops: Int) -> Bool {
    OfferGate.goes(since: stops, stops: self.stops, mayControl: isAllowed, locked: isLocked)
  }

  /// Whether what is being sent since input had stopped `stops` times still goes, as ``offerGoes(since:)`` says,
  /// though input waits on the session replaced: a transfer taken up goes on while that session lets go.
  ///
  /// - Parameter stops: ``stops`` as it began.
  /// - Returns: Whether it goes.
  func sendGoes(since stops: Int) -> Bool {
    OfferGate.goes(since: stops, stops: self.stops, mayControl: mayControl, locked: isLocked)
  }

  /// Whether the session was ended from this Mac.
  var isWithdrawn: Bool {
    state.withLock { $0.withdrawn }
  }

  /// Whether the session was ended from this Mac, or handed over, or its tasks are ending.
  var isShut: Bool {
    state.withLock { $0.withdrawn || $0.closed }
  }

  /// Withdraws it for the rest of the session: nothing more is posted, whatever Accessibility says.
  func withdraw() {
    let stopped = state.withLock { state in
      let stopped = !state.withdrawn
      state.stops += stopped ? 1 : 0
      state.withdrawn = true
      return stopped
    }
    told(if: stopped)
  }

  /// Calls `stopped` each time input stops being taken from now, until ``forget(_:)``.
  ///
  /// - Parameter stopped: Called off the gate's lock, on no particular thread.
  /// - Returns: What ``forget(_:)`` takes.
  func whenStopped(_ stopped: @escaping @Sendable () -> Void) -> Int {
    stopping.withLock { stopping in
      stopping.next += 1
      stopping.told[stopping.next] = stopped
      return stopping.next
    }
  }

  /// Stops calling what ``whenStopped(_:)`` was given.
  ///
  /// - Parameter token: What it returned.
  func forget(_ token: Int) {
    _ = stopping.withLock { $0.told.removeValue(forKey: token) }
  }

  private func told(if stopped: Bool) {
    guard stopped else {
      return
    }
    for stopped in stopping.withLock({ Array($0.told.values) }) {
      stopped()
    }
  }
}
