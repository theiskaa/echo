import Synchronization

/// Whether the person here lets one seated viewer unlock this Mac from its lock screen, shared by the service and that
/// viewer's session: as its paired record says when it was seated, then as the person changes it in Settings. Only the
/// person here changes it; nothing the viewer sends can. The service withdraws it the moment it decides the session
/// ends, before any wait, and a withdrawn grant never comes back. Every change reaches the session at once.
final class UnlockGrant: Sendable {
  private struct State {
    var allowed: Bool
    var withdrawn = false
    var told: (@Sendable (Bool) -> Void)?
  }

  private let state: Mutex<State>
  private let possible: Bool

  /// A grant as the person here gave it.
  ///
  /// - Parameters:
  ///   - allowed: Whether the viewer may unlock this Mac.
  ///   - possible: Whether it ever may: never one let in once, nor one that may only watch, whatever is answered for
  ///     its key while it is in.
  init(_ allowed: Bool, possible: Bool = true) {
    state = Mutex(State(allowed: allowed && possible))
    self.possible = possible
  }

  /// The person here changed it in Settings.
  ///
  /// - Parameter allows: Whether the viewer may unlock this Mac from now.
  func answer(_ allows: Bool) {
    // Told holding the lock, so two changes reach the session in the order they were made.
    state.withLock { state in
      guard !state.withdrawn, possible || !allows else {
        return
      }
      state.allowed = allows
      state.told?(allows)
    }
  }

  /// Withdraws it for good.
  func withdraw() {
    state.withLock { state in
      state.withdrawn = true
      state.told?(false)
    }
  }

  /// Tells `told` where the grant stands now, at once, then every change.
  ///
  /// - Parameter told: Called holding the grant's lock, on no particular thread.
  func follow(_ told: @escaping @Sendable (Bool) -> Void) {
    state.withLock { state in
      state.told = told
      told(state.allowed && !state.withdrawn)
    }
  }
}
