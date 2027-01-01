import EchoLink
import EchoWire
import Synchronization

/// What of a session's input goes now, read from one state: the session's ``InputPhase``, whether the viewer may
/// control this Mac, which takes both the person here letting it and Accessibility, set once a second by the session's
/// check, and whether the screen is locked, known from the start. Each use asks it as ``InputUse`` names it, without
/// asking macOS again. What it lets through is posted under its lock, and so is the let go as either shuts it, so no
/// key goes down after that let go. A class, as its `Mutex` can't be copied.
final class InputGate: Sendable {
  /// The state every read comes from.
  struct State {
    /// Where the session stands.
    var phase: InputPhase
    /// Whether Echo may post input here, which Accessibility says.
    var posts: Bool
    /// Whether the person here lets the viewer control this Mac.
    var granted: Bool
    /// Whether the screen is locked.
    var locked: Bool
    /// The newest lock notice it holds.
    var lockNumber: UInt64
    /// How many times input stopped being taken.
    var stops = 0
    /// How many times the viewer let go.
    var letGoes = 0
    /// Whether the viewer holds this Mac: input of its own was posted since it last let go.
    var held = false
    /// Whether the viewer may control this Mac.
    var allowed: Bool { granted && posts }
  }

  // Internal, not private, so a test can see that posting holds it.
  let state: Mutex<State>
  // Told once each time input stops being taken, by their tokens, as a fetch waiting on the viewer is.
  private let stopping = Mutex<(next: Int, told: [Int: @Sendable () -> Void])>((0, [:]))
  // Ends once the session it replaced let go, or this one ends first. Internal, not private, so a test can see a
  // placement waits on it.
  let release = Ending()
  /// Ends once the person here lets the viewer control this Mac, at once for one that may as it begins: what only such
  /// a viewer is given starts then.
  let given = Ending()

  /// Creates the gate.
  ///
  /// - Parameters:
  ///   - posts: Whether Echo may post input here to begin with.
  ///   - granted: Whether the person here lets the viewer control this Mac to begin with.
  ///   - waiting: Whether input waits until ``open()``, as while the session replaced lets go.
  ///   - lock: The lock to begin with, as posting knows it at once, and the notice that told it.
  init(_ posts: Bool, granted: Bool = true, waiting: Bool = false, lock: LockNotice) {
    state = Mutex(
      State(
        phase: waiting ? .waiting : .open,
        posts: posts,
        granted: granted,
        locked: lock.locked,
        lockNumber: lock.number
      )
    )
    if granted {
      given.finish()
    }
    if !waiting {
      release.finish()
    }
  }

  /// How many times input stopped being taken, by losing control, the lock or the end from here: a press noted before
  /// the last stop is no longer the viewer's.
  var stops: Int {
    state.withLock { $0.stops }
  }

  /// How many times input stopped being taken or the viewer let go: a paste offered before the last goes no more, as
  /// what the person copied since, there or here, is newer.
  var turns: Int {
    state.withLock { $0.stops + $0.letGoes }
  }

  /// The viewer let go, as the person left for their own device, or before giving control back.
  func viewerLetGo() {
    state.withLock { state in
      state.letGoes += 1
      state.held = false
    }
  }

  /// Input of the viewer's own other than a let go was posted: it holds this Mac until it lets go.
  ///
  /// - Returns: Whether it took hold now, holding nothing before.
  func viewerHeld() -> Bool {
    state.withLock { state in
      defer { state.held = true }
      return !state.held
    }
  }

  /// Whether the viewer holds this Mac: input of its own was posted since it last let go.
  var viewerHolds: Bool {
    state.withLock { $0.held }
  }

  /// Runs `body` under the gate's lock while the viewer holds this Mac and a use goes now, so what it does comes
  /// before any let go after it.
  ///
  /// - Parameters:
  ///   - use: The use.
  ///   - body: Given ``stops`` and ``turns`` now.
  func whileHeld(_ use: InputUse, _ body: (_ stops: Int, _ turns: Int) -> Void) {
    state.withLock { state in
      guard state.held, use.goes(in: state.phase), state.allowed, !state.locked else {
        return
      }
      body(state.stops, state.stops + state.letGoes)
    }
  }

  /// Whether what was offered once input had stopped or been let go `turns` times still goes as this use: only while
  /// neither happened since, and the use goes now.
  ///
  /// - Parameters:
  ///   - use: The use.
  ///   - turns: ``turns`` as it was offered.
  /// - Returns: Whether it goes.
  func lasts(_ use: InputUse, since turns: Int) -> Bool {
    state.withLock { $0.stops + $0.letGoes == turns && use.goes(in: $0.phase) && $0.allowed && !$0.locked }
  }

  /// Where the session stands.
  var phase: InputPhase {
    state.withLock { $0.phase }
  }

  /// Whether Echo may post input here, as last set.
  var posts: Bool {
    state.withLock { $0.posts }
  }

  /// Whether the viewer may control this Mac.
  var controls: Bool {
    state.withLock { $0.allowed }
  }

  /// What the viewer is told of controlling this Mac now: that it may, that it may only watch, or that Accessibility is
  /// off here.
  var controlNotice: Notice {
    state.withLock { $0.allowed ? .controlBack : $0.granted ? .accessibilityOff : .watchOnly }
  }

  /// Whether the screen is locked.
  var isLocked: Bool {
    state.withLock { $0.locked }
  }

  /// The newest lock notice the gate holds; 0 while none.
  var lockNumber: UInt64 {
    state.withLock { $0.lockNumber }
  }

  /// Whether the session was ended from here, or handed over, or its tasks are ending: no new picture starts.
  var isShut: Bool {
    phase == .closed || phase == .withdrawn
  }

  /// Whether a use goes in the phase the session is in, before the viewer's control and the lock are asked: one that
  /// doesn't is left as it is, as a transfer held to take up is for the next session.
  ///
  /// - Parameter use: The use.
  /// - Returns: Whether it does.
  func permits(_ use: InputUse) -> Bool {
    use.goes(in: phase)
  }

  /// Whether a use goes in this phase while the viewer may control this Mac, the lock aside.
  ///
  /// - Parameter use: The use.
  /// - Returns: Whether it does.
  func may(_ use: InputUse) -> Bool {
    state.withLock { use.goes(in: $0.phase) && $0.allowed }
  }

  /// Whether a use goes now: in this phase, while the viewer may control this Mac and the screen is unlocked.
  ///
  /// - Parameter use: The use.
  /// - Returns: Whether it does.
  func allows(_ use: InputUse) -> Bool {
    state.withLock { use.goes(in: $0.phase) && $0.allowed && !$0.locked }
  }

  /// Whether what began since input had stopped `stops` times still goes as this use: only while it never stopped
  /// since, and the use goes now.
  ///
  /// - Parameters:
  ///   - use: The use.
  ///   - stops: ``stops`` as it began.
  /// - Returns: Whether it goes.
  func goes(_ use: InputUse, since stops: Int) -> Bool {
    state.withLock { $0.stops == stops && use.goes(in: $0.phase) && $0.allowed && !$0.locked }
  }

  /// Waits until the session replaced has let go, or this one ends first; at once when nothing waits.
  func released() async {
    await release.wait()
  }

  /// The session replaced has let go of everything: input may be posted from now, unless the gate was closed first.
  func open() {
    state.withLock { state in
      if state.phase == .waiting {
        state.phase = .open
      }
    }
    release.finish()
  }

  /// Closes it as the session is handed over or its tasks end: nothing new begins, as a key read late must not go
  /// after the let go. Unlike ``withdraw()`` it is no stop: a transfer the link cut is kept to be taken up again, not
  /// cancelled.
  func close() {
    state.withLock { state in
      if state.phase != .withdrawn {
        state.phase = .closed
      }
    }
    release.finish()
  }

  /// Withdraws it for the rest of the session: nothing more goes, whatever Accessibility says.
  func withdraw() {
    let stopped = state.withLock { state in
      let stopped = state.phase != .withdrawn
      state.stops += stopped ? 1 : 0
      state.phase = .withdrawn
      return stopped
    }
    release.finish()
    told(if: stopped)
  }

  /// The screen locked or unlocked, as a notice told: one no newer than the notice the gate holds is dropped, as what
  /// it holds already says more.
  ///
  /// - Parameter notice: The notice.
  /// - Returns: Whether it was newer, and taken.
  @discardableResult
  func lock(_ notice: LockNotice) -> Bool {
    let (newer, stopped) = state.withLock { state in
      guard notice.number > state.lockNumber else {
        return (false, false)
      }
      let stopped = notice.locked && !state.locked
      state.stops += stopped ? 1 : 0
      state.locked = notice.locked
      state.lockNumber = notice.number
      return (true, stopped)
    }
    told(if: stopped)
    return newer
  }

  /// Changes whether Echo may post input here.
  ///
  /// - Parameters:
  ///   - posts: Whether it may.
  ///   - letGo: Lets go of everything posted, run as the viewer goes from controlling this Mac to not, before any input
  ///     after it.
  func set(_ posts: Bool, letGo: () -> Void = {}) {
    change(letGo) { $0.posts = posts }
  }

  /// The person here lets the viewer control this Mac, or not.
  ///
  /// - Parameters:
  ///   - granted: Whether it may.
  ///   - letGo: As ``set(_:letGo:)`` runs it.
  func grant(_ granted: Bool, letGo: () -> Void = {}) {
    change(letGo) { $0.granted = granted }
    if granted {
      given.finish()
    }
  }

  private func change(_ letGo: () -> Void, _ apply: (inout State) -> Void) {
    let stopped = state.withLock { state in
      let was = state.allowed
      apply(&state)
      let stopping = was && !state.allowed
      state.stops += stopping ? 1 : 0
      if stopping {
        letGo()
      }
      return stopping
    }
    told(if: stopped)
  }

  /// Posts a key or click only while keys go, under the gate's lock, so it never lands after the let go that shut it.
  /// The lock is posting's own to follow.
  ///
  /// - Parameter post: Posts it, and says whether it did.
  /// - Returns: The ``stops`` as it went, so what it asks for stops at any stop after; nil while shut, or when `post`
  ///   held it back.
  func admit(_ post: () -> Bool) -> Int? {
    state.withLock { state in
      guard InputUse.keys.goes(in: state.phase), state.allowed, post() else {
        return nil
      }
      return state.stops
    }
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
