import Synchronization

/// Whether a session's input is posted now: set once a second by the session's Accessibility check, read for every
/// event without asking macOS again, shut until the session it replaced has let go of everything, and withdrawn for
/// good when the session is ended from this Mac. It also follows the lock, for files dropped. What it lets through is
/// posted under its lock, and so is the let go as Accessibility shuts it, so no key goes down after that let go. A
/// class, as its `Mutex` can't be copied.
final class InputGate: Sendable {
  private let state: Mutex<(allowed: Bool, withdrawn: Bool, locked: Bool, waiting: Bool, stops: Int)>

  /// Creates the gate.
  ///
  /// - Parameters:
  ///   - allowed: Whether input is posted to begin with.
  ///   - waiting: Whether it stays shut until ``open()``, as while the session replaced lets go.
  init(_ allowed: Bool, waiting: Bool = false) {
    state = Mutex((allowed, false, false, waiting, 0))
  }

  /// How many times input stopped being taken, by losing control, the lock or the end from here: a press noted before
  /// the last stop is no longer the viewer's.
  var stops: Int {
    state.withLock { $0.stops }
  }

  /// The session replaced has let go of everything: input may be posted from now.
  func open() {
    state.withLock { $0.waiting = false }
  }

  /// Whether the screen is locked.
  var isLocked: Bool {
    state.withLock { $0.locked }
  }

  /// The screen locked or unlocked.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    state.withLock { state in
      state.stops += locked && !state.locked ? 1 : 0
      state.locked = locked
    }
  }

  /// Whether input is posted.
  var isAllowed: Bool {
    state.withLock { $0.allowed && !$0.withdrawn && !$0.waiting }
  }

  /// Changes it; once withdrawn, input stays shut whatever is set.
  ///
  /// - Parameters:
  ///   - allowed: Whether input is posted.
  ///   - letGo: Lets go of everything posted, run as it goes from allowed to not, before any input after it.
  func set(_ allowed: Bool, letGo: () -> Void = {}) {
    state.withLock { state in
      let stopping = !allowed && state.allowed
      state.stops += stopping ? 1 : 0
      state.allowed = allowed
      if stopping {
        letGo()
      }
    }
  }

  /// Posts input only while it is posted, under the gate's lock, so it never lands after the let go that shut it.
  ///
  /// - Parameter post: Posts it, and says whether it did.
  /// - Returns: Whether it went: false while shut, or when `post` held it back.
  func admit(_ post: () -> Bool) -> Bool {
    state.withLock { state in
      guard state.allowed, !state.withdrawn, !state.waiting else {
        return false
      }
      return post()
    }
  }

  /// Whether the gate's lock is held now, as while input is posted or let go of under it: checks that the two never
  /// overlap read it from inside either.
  var isBusy: Bool {
    state.withLockIfAvailable { _ in false } ?? true
  }

  /// Whether the session was ended from this Mac.
  var isWithdrawn: Bool {
    state.withLock { $0.withdrawn }
  }

  /// Withdraws it for the rest of the session: nothing more is posted, whatever Accessibility says.
  func withdraw() {
    state.withLock { state in
      state.stops += state.withdrawn ? 0 : 1
      state.withdrawn = true
    }
  }
}
