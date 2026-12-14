import Synchronization

/// Whether the person here lets one seated viewer hear this Mac, shared by the service and that viewer's session. The
/// service withdraws it the moment it decides the session ends or the viewer may no longer hear, before any wait, and a
/// withdrawn grant never comes back: the session stops its sound at once.
final class SoundGrant: Sendable {
  private struct State {
    var allows: Bool
    var withdrawn: [@Sendable () -> Void] = []
  }

  private let state: Mutex<State>

  /// A grant as the person here gave it.
  ///
  /// - Parameter allows: Whether the viewer may hear this Mac.
  init(allows: Bool) {
    state = Mutex(State(allows: allows))
  }

  /// Whether the viewer may hear this Mac now.
  var allows: Bool {
    state.withLock { $0.allows }
  }

  /// Withdraws it for good, telling whoever asked to be told.
  func withdraw() {
    let told = state.withLock { state -> [@Sendable () -> Void] in
      guard state.allows else {
        return []
      }
      state.allows = false
      defer { state.withdrawn = [] }
      return state.withdrawn
    }
    for tell in told {
      tell()
    }
  }

  /// Calls `told` once the grant is withdrawn, at once if it already is or never allowed.
  ///
  /// - Parameter told: Called once, on no particular thread.
  func whenWithdrawn(_ told: @escaping @Sendable () -> Void) {
    let now = state.withLock { state -> Bool in
      guard state.allows else {
        return true
      }
      state.withdrawn.append(told)
      return false
    }
    if now {
      told()
    }
  }
}
