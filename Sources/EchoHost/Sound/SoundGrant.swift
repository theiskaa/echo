import Synchronization

/// Whether the person here lets one seated viewer hear this Mac, shared by the service and that viewer's session: as
/// its paired record says when it was seated, then as the person answers, at the session's ask or in Settings. Only the
/// person here changes it; nothing the viewer sends can. The service withdraws it the moment it decides the session
/// ends or the viewer may no longer connect, before any wait, and a withdrawn grant never comes back. Every change
/// reaches the session's ``SoundGuard`` at once.
final class SoundGrant: Sendable {
  private struct State {
    var leave: Bool?
    var withdrawn = false
    var told: SoundGuard?
  }

  private let state: Mutex<State>
  private let paired: Bool
  private let ask: @Sendable (Bool) async -> Void
  private let hearing: @Sendable (Bool) async -> Void

  /// A grant as the person here gave it.
  ///
  /// - Parameters:
  ///   - leave: Whether the viewer may hear this Mac; nil until the person here answered, which they are asked to at
  ///     the viewer's first ask.
  ///   - paired: Whether the viewer came in as a paired Mac; one let in once never hears this Mac, whatever is
  ///     answered for its key while it is in.
  ///   - ask: Asks the person here to answer, as the viewer asks to hear it; told false once that ask ended unanswered,
  ///     as by a mute or a lock, so the question goes.
  ///   - hearing: Told when the viewer starts or stops hearing this Mac.
  init(
    leave: Bool?,
    paired: Bool = true,
    ask: @escaping @Sendable (Bool) async -> Void = { _ in },
    hearing: @escaping @Sendable (Bool) async -> Void = { _ in }
  ) {
    state = Mutex(State(leave: paired ? leave : false))
    self.paired = paired
    self.ask = ask
    self.hearing = hearing
  }

  /// Whether the viewer may hear this Mac now: nil until the person here answered, false once withdrawn.
  var leave: Bool? {
    state.withLock { $0.withdrawn ? false : $0.leave }
  }

  /// The person here answered: from now on the viewer may hear this Mac, or not, until they answer again. A no stops
  /// what it hears at once.
  ///
  /// - Parameter allows: Whether it may.
  func answer(_ allows: Bool) {
    // The guard is told holding the lock, so two changes reach it in the order they were made.
    state.withLock { state in
      guard !state.withdrawn, paired || !allows else {
        return
      }
      state.leave = allows
      state.told?.leave(allows)
    }
  }

  /// The person here stopped what the viewer hears: that ask is over for good, and only a new one is heard.
  func stop() {
    let told = state.withLock { $0.told }
    told?.expire()
  }

  /// Withdraws it for good, stopping what the viewer hears.
  func withdraw() {
    state.withLock { state in
      state.withdrawn = true
      state.told?.withdraw()
    }
  }

  /// Has the session's guard hear every change from now on, and where the grant stands now, at once.
  ///
  /// - Parameter soundGuard: The session's guard.
  func tell(_ soundGuard: SoundGuard) {
    state.withLock { state in
      state.told = soundGuard
      if state.withdrawn {
        soundGuard.withdraw()
      } else if let leave = state.leave {
        soundGuard.leave(leave)
      }
    }
  }

  /// Asks the person here whether the viewer may hear this Mac, unless they answered or it was withdrawn.
  func askPerson() async {
    guard state.withLock({ $0.leave == nil && !$0.withdrawn }) else {
      return
    }
    await ask(true)
  }

  /// The ask the person here was asked about ended before they answered: the question goes.
  func askedNoMore() async {
    await ask(false)
  }

  /// The viewer started or stopped hearing this Mac.
  ///
  /// - Parameter on: Whether it hears it now.
  func heard(_ on: Bool) async {
    await hearing(on)
  }
}
