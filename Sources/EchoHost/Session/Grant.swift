import Synchronization

/// Whether the person here lets one seated viewer do one thing on this Mac, control it or unlock it from its lock
/// screen, shared by the service and that viewer's session: as its paired record says when it was seated, or as the
/// person chose as they let it in, then as the person changes it in Settings. Only the person here changes it; nothing
/// the viewer sends can. A withdrawn grant never comes back. Every change reaches the session at once.
final class Grant: Sendable {
  private struct State {
    var allowed: Bool
    var withdrawn = false
    var told: (@Sendable (Bool) -> Void)?
  }

  private let state: Mutex<State>
  // Whether it may be given while the viewer is in: never to one let in once, whatever is answered for its key
  // meanwhile.
  private let mayBeGiven: Bool

  /// A grant as the person here gave it.
  ///
  /// - Parameters:
  ///   - allowed: Whether the viewer may.
  ///   - mayBeGiven: Whether it may be given while the viewer is in.
  init(_ allowed: Bool, mayBeGiven: Bool = true) {
    state = Mutex(State(allowed: allowed))
    self.mayBeGiven = mayBeGiven
  }

  /// Whether the viewer may now.
  var isAllowed: Bool {
    state.withLock { $0.allowed && !$0.withdrawn }
  }

  /// The person here changed it in Settings.
  ///
  /// - Parameter allows: Whether the viewer may from now.
  func answer(_ allows: Bool) {
    // Told holding the lock, so two changes reach the session in the order they were made.
    state.withLock { state in
      guard !state.withdrawn, mayBeGiven || !allows else {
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
