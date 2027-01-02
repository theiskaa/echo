import EchoLink
import EchoWire
import Foundation
import Synchronization

/// Watching another Mac: reach it, get in, pairing the first time, measure the link, then show its picture in the
/// window the app gives, acknowledging every frame the moment it arrives.
public actor ViewerSession {
  /// Reaches a Mac: its address, what the person calls it, this Mac's certificate, the key it must present, and how
  /// long to try.
  public typealias Dial = @Sendable (String, String, Identity, KeyHash?, Duration) async throws(LinkError) -> Link

  /// Reaches the Mac at its address on Echo's own port.
  public static let dialDirectly: Dial = { address, macName, identity, key, limit async throws(LinkError) in
    try await LinkDialer.dial(address, name: macName, identity: identity, expecting: key, within: limit)
  }

  /// Dials a standby link to the Mac a session is in, with the key its link proved, within the time given.
  typealias Standby = @Sendable (Duration) async throws(LinkError) -> Link

  // One probe every 50 ms while connected: a Wi-Fi radio that idles between packets adds tens of milliseconds to the
  // next one (pings to a Mac on 2.4 GHz Wi-Fi: 869 ms average at one a second, 59 ms at twenty), so the trickle
  // shortens every frame's and acknowledgement's wait, and keeps the clocks aligned. It is the fastest beat, which
  // every session starts at.
  static let probeInterval = Duration.milliseconds(Int(Beat.fastest))
  // The stats overlay counts in whole seconds.
  static let statsInterval = Duration.seconds(1)
  // What QUIC believes of the path is read each stats tick, and logged this often, so the state before any stall is on
  // record.
  static let healthEvery = 10
  // Silence is judged four times a second, against the thresholds of ``StallRule``.
  static let silenceCheck = Duration.milliseconds(250)
  // How long the picture asked for again waits for the Mac's answer before what kept it away shows again: well past the
  // time a Mac takes to start a picture or say it couldn't, so a Mac with nothing to answer leaves the person a button
  // to press rather than Connecting for good.
  package static let retryLasts = Duration.seconds(10)

  let identity: Identity
  let name: String
  let device: ViewerKind
  let store: PairedMacsStore
  let calls: SessionCalls
  let transfers: Transfers?
  let fetches: Fetches?
  let dial: Dial
  let awake: AwakeRule
  let clock: any Clock<Duration>
  // Time since the session was made, on its clock: when the last clock reply came, and so silence, are told by it.
  let elapsed: @Sendable () -> Duration
  // Host time, which every time on the wire and in the stats is on.
  let now: @Sendable () -> UInt64
  let playback: Playback
  // Every frame that arrived since the session was made, which the silence watch reads.
  let framesArrived = Atomic<Int>(0)
  // The bytes of those frames, drawn or not, which the stats read each second.
  nonisolated let bytesArrived = Atomic<Int>(0)
  // What each run's frames went through here, logged a second at a time beside the shared Mac's of the same run.
  let measure = ViewerMeasure()
  let outbox: InputOutbox
  // The let goes put in the outbox on the link now, which tell whether the Mac's word that nothing was copied answers
  // the newest.
  let letGoes = Mutex(LetGoTally())
  // What the app asked, set from it without waiting. One task tells the shared Mac what it is to be told, woken by
  // `asked`, so a cap or focus wanted leaves before the viewport given after it and the newest is the last the Mac
  // hears.
  let asks = Mutex(SessionAsks())
  let asked = Newest<Void>()
  // Every change in whether the window can be seen: the display is held awake only while it can, and a picture that
  // comes back is drawn again.
  let sights = Newest<Bool>()
  // Asks to draw the newest picture again, as a new viewport needs, heard by a task of its own: a draw held up behind a
  // long decode or a drawable that doesn't come never holds the Mac's next viewport, and asks that come meanwhile are
  // drawn once, after it.
  let redraws = Newest<Void>()
  // Asks for what QUIC believes of the path, read in a task of its own so a slow report never holds the silence check
  // up: each second for the refresh rule, and logged when asked so. An ask that comes while a read is out replaces the
  // one waiting, so reads never pile up on a stuck link; a log asked for then may give way to the next second's read.
  let healthAsks = Newest<Bool>()
  // The shared Mac's routes, kept with it in a task of their own, so the control lane's reader never waits on the
  // Keychain.
  let routeLists = Newest<Routes>()
  // What counts the link the session runs on, once in: read from the app without waiting, and kept once the link goes.
  let counting = Mutex(LinkTally?.none)
  // Where the running link's sound hears, in order, the person's asks and what the control lane's reader passes on,
  // with what plays it, so a mute silences it at once; none between links, so a press made then is dropped and every
  // link starts silent.
  let sound = Mutex<(line: AsyncStream<SoundEvent>.Continuation, hearing: Hearing)?>(nil)
  // Whether the picture published last is live, beside which sound may play: read by a press from any thread.
  let soundMayPlay = Mutex(false)
  // What the device says of its network now, which picks the profile sound is asked in: read by the link's sound at
  // each event, and kept from link to link.
  let network = Mutex(SoundNetwork())
  // The speaker sound plays on.
  let soundOutput: SoundOutput
  // The displays the Mac listed in the visit's session before, which stand until it lists them in this one; none in a
  // visit's first.
  let displaysBefore: [DisplayInfo]
  // Whether those still stand: the Mac has neither listed a display nor started a picture in this session.
  var goesByBefore: Bool
  var watching: Watching?
  private var published: Watching?
  // Counts the asks for the picture again, so only the latest one's wait for an answer acts.
  var retries = 0
  var clocks = ClockAlignment()
  var stats = Stats()
  // Stats ticks since sound began playing, for its log lines.
  var soundTicks = 0
  var tries = KeyFrameTries()
  var liveness = Liveness()
  var refresh = RefreshRule()
  var wakefulness: Wakefulness
  var activity: (any NSObjectProtocol)?
  // When the last frame came that was more than a small change, on the session's clock, noted under the screen's rule
  // alone: a still picture lets the screen sleep.
  var lastFrame: Duration?
  // This session's turn at fetching, which its offers go up with.
  var fetching: Fetches.Session?
  // The standby that took over, once one has: never overtaken by giving up, and never lost however the session ends.
  var inHand: Link?
  // The shared Mac's routes, as kept with it when it let this one in and as it told since, where a standby is dialled
  // too without waiting on the Keychain.
  var routes: [TailnetRoute] = []

  /// Creates a session, not yet connected.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - name: This device's name.
  ///   - device: What kind of device this is, which its hello says.
  ///   - store: The paired Macs, where the Mac is remembered once in.
  ///   - clock: What every wait of the session sleeps on, and what its silence is told by; the continuous clock unless
  ///     said.
  ///   - now: Host time, which what it sends is stamped with and each clock reply's round trip is told by; this
  ///     device's own unless said.
  ///   - copied: Called with text copied on the shared Mac, on no particular thread.
  ///   - nothingCopied: Called with the shared Mac's word that a let go sent nothing copied there, on no particular
  ///     thread, for ``answersNewest(_:)`` to judge where it is acted on.
  ///   - offered: Called with files or a picture copied on the shared Mac, offered as this Mac let go, and the
  ///     session's turn at fetching, on no particular thread.
  ///   - dragged: Called with the files a drag on the shared Mac carries, offered as the pointer left the picture with
  ///     the press that began it, and the session's turn at fetching, on no particular thread.
  ///   - pointerShape: Called with the shared Mac's pointer's shape, on no particular thread, for a viewer that shows
  ///     it, as the shared Mac leaves its pointer out of the picture for a viewer that controls; none is told unless
  ///     given.
  ///   - focus: Called with where the shared Mac's focus is, on no particular thread, for a viewer that asks for it
  ///     with ``wantFocus(_:)``; none is told unless given.
  ///   - keyRepeat: Called with how the shared Mac repeats a held key, on no particular thread, once it is asked and as
  ///     it changes there; none is asked for unless given.
  ///   - refused: Called with each system action the shared Mac couldn't carry out, on no particular thread.
  ///   - things: Called with what the shared Mac says can be opened there by name, on no particular thread, once it
  ///     is asked (``askThings(_:)``).
  ///   - tailnetMacs: Called with the Macs on the shared Mac's tailnet and its key, on no particular thread, for a
  ///     viewer that can't read Tailscale itself, which asks for them once let in; none is asked for unless given, as a
  ///     Mac reads its own Tailscale.
  ///   - transfers: The visit's dropped files, sent on this session's link while it lasts.
  ///   - fetches: The visit's fetches of what the shared Mac offers, made on this session's link while it lasts.
  ///   - displays: The displays the shared Mac listed in the visit's session before, which stand until it lists them
  ///     again, so its picture is asked for and shows without waiting for the list; none unless said, as in a visit's
  ///     first.
  ///   - soundOutput: The speaker the shared Mac's sound plays on, once the person asks for it; none unless said.
  ///   - dial: How the Mac is reached; directly unless said.
  ///   - awake: What it keeps awake while the Mac shows.
  ///   - report: Called as the connection moves on, on no particular thread.
  public init(
    identity: Identity,
    name: String,
    device: ViewerKind,
    store: PairedMacsStore,
    clock: any Clock<Duration> = ContinuousClock(),
    now: @escaping @Sendable () -> UInt64 = HostTime.now,
    copied: @escaping @Sendable (ClipboardText) -> Void,
    nothingCopied: @escaping @Sendable (NothingCopied) -> Void = { _ in },
    offered: @escaping @Sendable (FilesOffered, Fetches.Session) -> Void = { _, _ in },
    dragged: @escaping @Sendable (DragOffered, Fetches.Session) -> Void = { _, _ in },
    pointerShape: (@Sendable (PointerShape) -> Void)? = nil,
    focus: (@Sendable (Focus) -> Void)? = nil,
    keyRepeat: (@Sendable (KeyRepeatPace) -> Void)? = nil,
    refused: @escaping @Sendable (SystemAction) -> Void = { _ in },
    things: @escaping @Sendable (ThingsHeard) -> Void = { _ in },
    tailnetMacs: (@Sendable (KeyHash, [TailnetMac]) -> Void)? = nil,
    transfers: Transfers? = nil,
    fetches: Fetches? = nil,
    displays: [DisplayInfo] = [],
    soundOutput: SoundOutput = .none,
    dial: @escaping Dial = dialDirectly,
    awake: AwakeRule,
    report: @escaping @Sendable (ViewerState) -> Void
  ) {
    self.identity = identity
    self.name = name
    self.device = device
    self.store = store
    self.clock = clock
    elapsed = clock.elapsed()
    self.now = now
    outbox = InputOutbox(clock: clock)
    self.soundOutput = soundOutput
    playback = Playback(clock: clock, now: now)
    calls = SessionCalls(
      report: report,
      copied: copied,
      nothingCopied: nothingCopied,
      offered: offered,
      dragged: dragged,
      pointerShape: pointerShape,
      focus: focus,
      keyRepeat: keyRepeat,
      refused: refused,
      things: things,
      tailnetMacs: tailnetMacs
    )
    self.transfers = transfers
    self.fetches = fetches
    displaysBefore = displays
    goesByBefore = !displays.isEmpty
    self.dial = dial
    self.awake = awake
    wakefulness = Wakefulness(pictureVisible: true, rule: awake)
  }

  /// Connects and stays connected until cancelled, the link ends, or it hands over to a standby link.
  ///
  /// - Parameters:
  ///   - address: The Mac's host name or address.
  ///   - macName: What the person calls it.
  ///   - key: The key paired with that address, or nil; nil still pins a key paired at exactly this address since, as
  ///     on a reconnect in the visit that paired.
  ///   - answered: Where the visit's last link reached the Mac, which is dialled first, for the same key as every other
  ///     address; nil before one, and never dialled while no key is expected.
  ///   - invite: The invite scanned off the Mac's screen, if any: the dial pins its key, its route is dialled beside
  ///     the address, and its proof pairs in place of a code. One for another key than the visit expects, or than a
  ///     Mac already opened at the address, its host or its route, ends the session as
  ///     ``LinkError/otherMacPaired(_:)``, with nothing dialled or remembered: a code never takes a paired Mac's
  ///     place. A paired Mac's own code opens it wherever the code says it is.
  ///   - standby: A standby link the session before handed over, which this one gets in on rather than dialling; once
  ///     in, its first input lets go of everything, so nothing held across the handover stays down there, and nothing
  ///     queued before it was in goes.
  ///   - confirm: Asks the person here whether the code matches the other Mac's, when pairing.
  /// - Returns: How it ended: the ``LinkError`` that ended it (``LinkError/closed`` when it was cancelled or the other
  ///   Mac left), its silent link given up, or the standby it handed over to; with how long the link answered once in.
  public func connect(
    to address: String,
    called macName: String,
    expecting key: KeyHash?,
    answered: String? = nil,
    invite: Invite? = nil,
    over standby: Link? = nil,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async -> SessionEnd {
    calls.report(.connecting)
    let link: Link
    if let standby {
      link = standby
    } else {
      let paired = if let key { key } else { await store.key(at: address) }
      if let invite, paired != invite.keyHash {
        guard paired == nil, await store.other(at: invite) == nil else {
          return .ended(.otherMacPaired(macName), inFor: nil)
        }
      }
      let pinned = paired ?? invite?.keyHash
      // The code is the newest word on where the Mac is, so its route comes before any kept.
      let routes = (invite?.route.map { [$0] } ?? []) + (await store.routes(at: address, key: pinned))
      // Where the paired Mac was last opened, as the address asked may be one only a list gone stale gave.
      let kept = if let pinned { await store.mac(with: pinned)?.address } else { String?.none }
      do throws(LinkError) {
        link = try await reach(
          address,
          called: macName,
          expecting: pinned,
          answered: pinned == nil ? nil : answered,
          kept: kept,
          routes: routes,
          within: LinkDialer.limit
        )
      } catch {
        return .ended(error, inFor: nil)
      }
    }
    let visited = await Result { () async throws(LinkError) in
      try await visit(
        link,
        at: address,
        called: macName,
        invite: invite,
        afterHandover: standby != nil,
        confirm: confirm
      )
    }
    let end = ended(visited)
    // Every lane has stopped, whoever ended the session.
    link.discard()
    return end
  }

  // Only a change is reported, so a clock reply every 50 ms doesn't redraw the app.
  func publish() {
    guard let watching, watching != published else {
      return
    }
    // Sound plays only beside a live picture: a lock, a picture that stopped or a Mac gone quiet mutes it, and only a
    // new press asks again.
    soundMayPlay.withLock { $0 = watching.soundMayPlay }
    if !watching.soundMayPlay, watching.sound.isActive {
      wantSound(false)
    }
    published = watching
    calls.report(.connected(watching))
  }
}
