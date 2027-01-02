import EchoLink
import EchoWire
import Foundation

/// Sharing this Mac: listens while sharing is on, lets in the Macs the person here allowed, and asks the person about
/// a Mac it doesn't know, one at a time and a few times a minute at most. It runs one viewer's session at a time; a
/// new one replaces it once let in. It also makes the invites a code this Mac shows carries, and holds them good.
public actor HostService {
  struct Waiting {
    let number: Int
    // How many times its leave was taken back as it began to be asked about.
    let revocations: Int
    let request: PairingRequest
    let answer: CheckedContinuation<Bool, Never>
    let expiry: Task<Void, Never>
  }

  struct Current {
    let number: Int
    let key: KeyHash
    let end: AsyncStream<Closing>.Continuation
    // Whether the viewer may hear this Mac, withdrawn the moment its session is to end.
    let soundGrant: SoundGrant
    // Whether the viewer may control this Mac, which the session's own end stops.
    let controlGrant: Grant
    // Whether the viewer may unlock this Mac from its lock screen, withdrawn as the sound's is.
    let unlockGrant: Grant
    // Finishes once the session has ended and its picture is stopped or kept.
    let done: AsyncStream<Void>
  }

  /// How the service listens: given whether a key may connect here, the work for each connected Mac, and what to call
  /// once it listens, until cancelled.
  typealias Listen =
    @Sendable (
      @escaping @Sendable (KeyHash) async -> Bool,
      @escaping @Sendable (Link) async -> Void,
      _ opened: @escaping @Sendable () -> Void
    ) async throws(LinkError) -> Void

  /// What the person chose beyond allowing a Mac.
  struct Choice {
    let control: Bool
    let remember: Bool
    // Whether it may hear this Mac, as the person here chose on the prompt.
    let hear: Bool
    // Whether it may unlock this Mac from its lock screen, as the person here chose on the prompt.
    let unlock: Bool
    // How many times the Mac's leave was taken back as it was asked about, so a Remember chosen then never puts back
    // what a Forget since took away.
    let revocations: Int
  }

  // A Mac the person here answered for, until it is let in or not: what they chose, and whether it was saved as they
  // asked.
  struct Pending {
    let choice: Choice
    var saved = false
  }

  // Enough for a mistyped name or a second try, too few to keep trying until the code matches another Mac's, or to
  // keep a prompt in the person's face.
  static let triesPerMinute = 3
  static let minute = Duration.seconds(60)
  /// Stop holds through a viewer's whole retry window even if its notice was lost on a stalled link, so the Mac is
  /// turned away rather than let back in: a viewer gives a silent link up within ``ComeBack/silence``, starts no try
  /// past ``ComeBack/tries`` from then, and a try is let in within its 5 s dial; the rest is room for a slow hello.
  public static let stopHolds = Duration.seconds(150)
  // Tailscale's answer asked for this recently is used again for a pairing code and by sessions waiting together, so
  // making codes doesn't start Tailscale each time; a session's routes and list come from an ask made after it began.
  static let routesHold = Duration.seconds(60)
  static let secretBytes = 0..<16
  // A copy of Echo quitting holds the port until it is gone: listening is tried this many times, this far apart,
  // before this Mac is said not to listen.
  static let listenTries = 10
  static let listenRetry = Duration.milliseconds(500)

  let identity: Identity
  // The name the next Mac to connect is welcomed with.
  var name: String
  let store: PairedMacsStore
  let advert: Advert?
  let tailnet: Tailnet?
  // This Mac's routes and its own user's other Macs as Tailscale last gave them, the number of the ask that gave them,
  // and when it ended.
  var tailnetHeard: (answer: TailnetAnswer, ask: Int, at: Duration)?
  // The ask of Tailscale under way, its number, and the sessions waiting on its answer.
  var askingTailnet: (ask: Int, waiting: [AsyncStream<TailnetAnswer?>.Continuation])?
  // How many asks of Tailscale have started, each numbered by the count with it: an answer from an ask numbered past
  // the count at some moment was asked after it.
  var tailnetAsks = 0
  let pause: @Sendable (Duration) async throws -> Void
  let elapsed: @Sendable () -> Duration
  // Listens, told whether a key may connect here so its connections skip the door; a test listens its own way.
  let listen: Listen
  // This Mac's screen, input, landing place and lock.
  let machine: Machine
  // Transfers whose link was cut, held for the same Mac to take up in its next session.
  let drops: HeldTransfers<HeldDrop>
  let fetches: HeldTransfers<Offered>
  private let report: @Sendable (HostState) -> Void
  var state = HostState() {
    didSet {
      if state != oldValue {
        report(state)
      }
    }
  }
  var connections = 0
  var tries: [Duration] = []
  // The invites of the codes this Mac shows, each good once for a minute.
  var invites = Invites()
  // The link whose scan used an invite, until its request reaches the person; none once the invites end.
  var scanned: Int?
  // Watches the lock while invites may be good, as a lock ends them.
  var lockWatch: Task<Void, Never>?
  var exchanging: Int?
  var waiting: Waiting?
  // The links whose Mac the person answered for, by number, until admission is over.
  var pending: [Int: Pending] = [:]
  // How many times each key was taken back here, so a Mac being let in as it is, or remembered as the person chose
  // then, is turned away before its session.
  nonisolated let revocations = Revocations()
  var current: Current?
  // The letting go of the last session seated, which the next one waits for even once no session runs between them.
  var lastLettingGo: LettingGo?
  var stopping: [CheckedContinuation<Void, Never>] = []
  // Set once sharing is being turned off: a service is used once, so a Mac let in from then on is told it ended.
  var sharingStops = false
  // Set once the tools that make this Mac's picture were asked to get ready: once in the service's life, as they stay
  // in this process.
  var isWarmed = false
  // What a Mac let in as sharing is turned off is told, as the session running is.
  var farewell = Closing.goodbye
  // Set once sharing closed for an app update: a Mac arriving from then on is told nothing, as the update is no Stop.
  var closedForUpdate = false
  // Fires once this Mac keeps too much of what connections left (`EndedConnections`): no Mac more is let in, while
  // the session running goes on to its end.
  let full: Ending
  // Macs past admission whose serve hasn't finished: stop() waits for them too, so each is told before the task ends.
  var letIn = 0
  // Macs the person here stopped, and when.
  var stopped: [KeyHash: Duration] = [:]
  // The noes to a Mac controlling this one, to one unlocking it, and to one hearing it, still being saved.
  var controlNoes = NoesSaving()
  var unlockNoes = NoesSaving()
  var hearNoes = NoesSaving()
  // The picture a session left running, a moment, for its viewer's next session.
  var warm = WarmCapture()
  // How far the copies made here went to the last session's viewer.
  private var copiesSeen = CopiesSeen()
  // How long a new session of the same viewer waits for the one it replaces to leave its picture: that takes a turn
  // or two once the old session's input has let go, so this only bounds one slow to end.
  static let keptWait = Duration.milliseconds(500)
  // Sessions this Mac ended, by number, and when, so how long each took to finish is logged: one that keeps capturing
  // after it was replaced runs two pictures at once.
  var ending: [Int: Duration] = [:]
  // When the last session ended, as its viewer may still be trying to come back (``IdleRule``).
  private(set) var lastEnded: Duration?

  /// Creates the service, not yet listening.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - name: This Mac's name, as viewers show it.
  ///   - store: The paired Macs.
  ///   - advert: How this Mac shows itself on the local network, if at all.
  ///   - tailnet: Where this Mac's own routes into the tailnet come from, told to each viewer it lets in.
  ///   - hidden: Echo's windows the picture leaves out: those showing another Mac, and the drop's panel.
  ///   - opening: The guard's opening for the drop's own events.
  ///   - arrivals: Echo's own folder where dropped files arrive, a folder for each session in it, and one where drops
  ///     the link cut wait to be taken up.
  ///   - kept: Echo's own folder where dropped files stay once handed over, for as long as ``KeptFolder`` keeps them.
  ///   - sent: Where files a viewer sends to be kept go, made as the first comes: Echo in the person's Downloads.
  ///   - report: Called with every change, on no particular thread.
  public init(
    identity: Identity,
    name: String,
    store: PairedMacsStore,
    advert: Advert?,
    tailnet: Tailnet,
    hidden: HiddenWindows,
    opening: DropOpening,
    arrivals: URL,
    kept: URL,
    sent: URL,
    report: @escaping @Sendable (HostState) -> Void
  ) {
    self.init(
      identity: identity,
      name: name,
      store: store,
      advert: advert,
      tailnet: tailnet,
      clock: ContinuousClock(),
      machine: .live(hiding: hidden, opening: opening, arrivals: arrivals, kept: kept, sent: sent),
      report: report
    )
  }

  /// Throws away whatever dropped files a session left arriving, as when Echo quit before it ended, and drops the link
  /// cut that wait to be taken up, unless another copy of Echo still runs and may hold them; and kept drops past their
  /// time: at launch.
  ///
  /// - Parameters:
  ///   - arrivals: Echo's own folder where dropped files arrive.
  ///   - kept: Echo's own folder where dropped files stay once handed over.
  /// - Returns: This copy's hold on the arrivals, kept for as long as it runs.
  public static func clearArrivals(_ arrivals: URL, kept: URL) -> ArrivalsClaim {
    let claim = ArrivalsClaim(arrivals)
    // Unstructured: a walk of the kept folder that runs to its end on its own, so launch doesn't wait on the disk.
    Task.detached(priority: .utility) {
      KeptFolder.prune(kept, now: .now)
    }
    return claim
  }

  /// Switches back off the accessibility trees of the Chromium apps Echo switched on to follow a viewer's focus into
  /// them: at launch, those a copy of Echo that ended without switching them off left on, and as Echo quits, its own,
  /// whether or not its sessions have ended yet.
  @MainActor
  public static func switchOffWebTrees() {
    WebTrees.live.letGo()
  }

  /// Creates the service on a clock and a machine given, as tests do.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - name: This Mac's name, as viewers show it.
  ///   - store: The paired Macs.
  ///   - advert: How this Mac shows itself on the local network, if at all.
  ///   - tailnet: Where this Mac's own routes into the tailnet come from, if it has any.
  ///   - clock: What every wait and every age is told by.
  ///   - machine: This Mac's screen, input, landing place and lock.
  ///   - listen: How it listens; on Echo's port, as `LinkListener` does, unless said.
  ///   - full: Fires once this Mac keeps too much of what connections left; as `EndedConnections` says, unless said.
  ///   - report: Called with every change, on no particular thread.
  init<C: Clock>(
    identity: Identity,
    name: String,
    store: PairedMacsStore,
    advert: Advert?,
    tailnet: Tailnet?,
    clock: C,
    machine: Machine,
    listen: Listen? = nil,
    full: Ending = EndedConnections.kept.filled,
    report: @escaping @Sendable (HostState) -> Void
  ) where C.Duration == Duration {
    self.listen = listen ?? Self.listening(as: identity, advert: advert)
    self.full = full
    self.identity = identity
    self.name = name
    self.store = store
    self.advert = advert
    self.tailnet = tailnet
    pause = { try await clock.sleep(for: $0) }
    elapsed = clock.elapsed()
    self.machine = machine
    drops = HeldTransfers(pause: pause, discard: { $0.discard() })
    fetches = HeldTransfers(pause: pause)
    self.report = report
  }

  // Listens on Echo's port, as this Mac.
  private static func listening(as identity: Identity, advert: Advert?) -> Listen {
    { paired, session, opened throws(LinkError) in
      try await LinkListener(identity: identity, advert: advert, paired: paired)
        .run(session, opened: opened)
    }
  }

  /// Listens until cancelled; cancelling ends the session and a request still waiting.
  ///
  /// - Throws: ``LinkError/cantListen`` when the port still can't be listened on after a few tries,
  ///   ``LinkError/overfull`` once this Mac keeps too much of what connections left, ``LinkError/closed`` once
  ///   cancelled.
  public func run() async throws(LinkError) {
    defer {
      answer(false)
      endInvites()
      endSession()
      forgetHeld()
      stopWarm()
    }
    // Any Mac may reach the hello: an unknown one is asked about, within the limit on tries. A Mac that may connect
    // here skips the door, as the list says at that moment with no Keychain read, so one taken back waits like others.
    let paired: @Sendable (KeyHash) async -> Bool = { [allowed = store.allowedHere] key in
      allowed.contains(key)
    }
    let session: @Sendable (Link) async -> Void = { [weak self] link in
      await self?.arrived(link)
    }
    async let _: Void = filling()
    try await listening(paired, session)
  }

  // Listens, trying again while the port can't be listened on, as a copy of Echo quitting may hold it a moment yet.
  private func listening(
    _ paired: @escaping @Sendable (KeyHash) async -> Bool,
    _ session: @escaping @Sendable (Link) async -> Void
  ) async throws(LinkError) {
    var tries = 1
    while true {
      let began = elapsed()
      do throws(LinkError) {
        try await listen(paired, session) { [weak self] in
          // Unstructured: the listener says it opened from Network's queue; the service hears it on its own.
          Task { await self?.listened() }
        }
        return
      } catch .cantListen {
        // A listener that ran a while before it failed starts its tries again: they are for one outage, not for the
        // service's whole life.
        let ranAWhile = elapsed() - began > Self.listenRetry * Self.listenTries
        guard ranAWhile || tries < Self.listenTries else {
          throw .cantListen
        }
        tries = ranAWhile ? 2 : tries + 1
        state.isListening = false
        Log.sharing.notice("Listening again in a moment, in case a copy of Echo quitting still holds the port")
        do {
          try await pause(Self.listenRetry)
        } catch {
          throw .closed
        }
      }
    }
  }

  // Once this Mac keeps too much the person hears it at once, though the session running goes on: no Mac more is let
  // in, and one asking is told no, so the listener stops as soon as that session is over.
  private func filling() async {
    await full.wait()
    guard !Task.isCancelled else {
      return
    }
    answer(false)
    endInvites()
    // Said at once, so no one hears of the one without the other.
    var filled = state
    filled.problem = .overfull
    filled.isFull = true
    state = filled
  }

  /// This Mac's name changed: the next Mac to connect is welcomed with it. The local network's advert keeps the name it
  /// was registered with until sharing starts again.
  ///
  /// - Parameter name: This Mac's name, as viewers show it.
  public func rename(_ name: String) {
    self.name = name
  }

  /// The person here clicked Stop: the session ends, and its Mac is turned away for a while, in case the notice
  /// never reached it.
  public func stopSession() {
    if let key = current?.key {
      stopped[key] = elapsed()
      state.stops += 1
      forget(key)
      stopWarm(for: key)
    }
    endSession()
  }

  /// Ends the current session: the person here sees it end at once, as the viewer is told.
  public func endSession() {
    end(.goodbye)
  }

  // Ends the session running as `closing` says.
  func end(_ closing: Closing) {
    guard let current else {
      return
    }
    if ending[current.number] == nil {
      ending[current.number] = elapsed()
    }
    current.soundGrant.withdraw()
    current.unlockGrant.withdraw()
    current.end.yield(closing)
    current.end.finish()
    // Handing over, the same viewer's next session follows at once: this Mac's banner doesn't flicker for it.
    if closing != .handOver {
      clearViewer()
    }
  }

  /// Ends the current session, telling the viewer, and returns once it is over: what turning sharing off does before
  /// it stops listening, so the viewer hears the session ended instead of trying to reconnect.
  ///
  /// - Parameter otherAccount: Whether it stops as another account came in front on this Mac, which the viewer is told.
  public func stop(otherAccount: Bool = false) async {
    let closing: Closing = otherAccount ? .otherAccount : .goodbye
    sharingStops = true
    farewell = closing
    // Before anything is waited for: the session, or one seated and waiting to start, ends now, and its input with it.
    end(closing)
    endInvites()
    stopWarm()
    await drops.close()
    await fetches.close()
    guard current != nil || letIn > 0 else {
      return
    }
    await withCheckedContinuation { finished in
      stopping.append(finished)
      end(closing)
    }
  }

  /// A Mac may no longer open this one without asking, and its session ends at once if it is the one connected, even
  /// when the list then can't be saved; one being let in as it is forgotten is turned away once in.
  ///
  /// - Parameter key: Its key's hash.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved.
  public func stopAllowing(_ key: KeyHash) async throws(LinkError) {
    revocations.revoke(key)
    // Before the save, which may wait for another copy of Echo or fail.
    endVisit(of: key)
    try await store.stopAllowing(key)
    await drops.drop(key)
    await fetches.drop(key)
    // Back while the list still allowed it, the Mac may have been let in again.
    endVisit(of: key)
  }

  private func endVisit(of key: KeyHash) {
    stopWarm(for: key)
    if current?.key == key {
      endSession()
    }
  }

  // A session over, however it ended: no longer the one running, unless a newer one took its place.
  func over(_ number: Int) {
    if let since = ending.removeValue(forKey: number) {
      let took = (elapsed() - since) / .milliseconds(1)
      Log.sharing.notice("A session ended here finished \(Int(took), privacy: .public) ms after")
    }
    if current?.number == number {
      current = nil
      lastEnded = elapsed()
      clearViewer()
    }
  }

  // A session starts to read the copies made here: from where its viewer's last session left them, if it is back at
  // once.
  func beginCopies(_ number: Int, for key: KeyHash) -> Int? {
    copiesSeen.begin(number, for: key, at: elapsed())
  }

  // A session let go of everything, having seen the copies made here up to `count`.
  func endCopies(_ number: Int, for key: KeyHash, through count: Int) {
    copiesSeen.end(number, for: key, through: count, at: elapsed())
  }

  // Once no session runs and no Mac is still being let in or told goodbye, stop() returns.
  func settle() {
    guard current == nil, letIn == 0 else {
      return
    }
    for finished in stopping {
      finished.resume()
    }
    stopping = []
  }
}
