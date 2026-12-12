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
  // shortens every frame's and acknowledgement's wait, and keeps the clocks aligned.
  static let probeInterval = Duration.milliseconds(50)
  // The stats overlay counts in whole seconds.
  static let statsInterval = Duration.seconds(1)
  // What QUIC believes of the path is read each stats tick, and logged this often, so the state before any stall is on
  // record.
  static let healthEvery = 10
  // Silence is judged four times a second, against the thresholds of ``StallRule``.
  static let silenceCheck = Duration.milliseconds(250)

  private let identity: Identity
  private let name: String
  private let store: PairedMacsStore
  private let report: @Sendable (ViewerState) -> Void
  private let copied: @Sendable (ClipboardText) -> Void
  private let offered: @Sendable (FilesOffered, Fetches.Session) -> Void
  private let dragged: @Sendable (DragOffered, Fetches.Session) -> Void
  private let pointerShape: (@Sendable (PointerShape) -> Void)?
  private let focus: (@Sendable (Focus) -> Void)?
  private let refused: @Sendable (SystemAction) -> Void
  private let transfers: Transfers?
  private let fetches: Fetches?
  private let dial: Dial
  private let awake: AwakeRule
  private let clock: any Clock<Duration>
  // Time since the session was made, on its clock: when the last clock reply came, and so silence, are told by it.
  private let elapsed: @Sendable () -> Duration
  private let playback = Playback()
  private let arrivals = ArrivalTally()
  // What the shared Mac is still to be told: the newest viewport not yet sent, the newest cap asked for, and whether
  // focus is wanted, each set from the app without waiting. One task tells them, woken by `asked`, so a cap or focus
  // wanted leaves before the viewport given after it and the newest is the last the Mac hears.
  private let telling = Mutex((viewport: Viewport?.none, cap: FrameCap?.none, focus: Bool?.none))
  private let tellings: AsyncStream<Void>
  private let asked: AsyncStream<Void>.Continuation
  // The cap the shared Mac holds in this session: 60 until it is told another.
  private var capTold = FrameCap.sixty
  // Whether the shared Mac was told focus is wanted in this session: none is until it is.
  private var focusTold = false
  // How long a still picture keeps the screen lit, once the app gave another time than the rule's own.
  private let screenQuiet = Mutex(Duration?.none)
  // What the window shows now, set from the app without waiting: stats are summarised, and the picture drawn, only
  // while they show, and frames decoded only until the viewer leaves.
  private let showing = Mutex((stats: false, picture: true, decodes: true))
  // Every change in whether the window can be seen, the newest kept: the display is held awake only while it can, and a
  // picture that comes back is drawn again.
  private let sights: AsyncStream<Bool>
  private let sighted: AsyncStream<Bool>.Continuation
  // Asks for what QUIC believes of the path, read in a task of its own so a slow report never holds the silence check
  // up: each second for the refresh rule, and logged when asked so. An ask that comes while a read is out replaces the
  // one waiting, so reads never pile up on a stuck link; a log asked for then may give way to the next second's read.
  private let healthAsks: AsyncStream<Bool>
  private let askHealth: AsyncStream<Bool>.Continuation
  // The shared Mac's routes, kept with it in a task of their own, so the control lane's reader never waits on the
  // Keychain; the newest replaces any waiting.
  private let routeLists: AsyncStream<Routes>
  private let heardRoutes: AsyncStream<Routes>.Continuation
  private let outbox = InputOutbox()
  // What counts the link the session runs on, once in: read from the app without waiting, and kept once the link goes.
  private let counting = Mutex(LinkTally?.none)
  private var watching: Watching?
  private var published: Watching?
  private var clocks = ClockAlignment()
  private var stats = Stats()
  private var tries = KeyFrameTries()
  private var lastReply: Duration = .zero
  private var wakefulness: Wakefulness
  private var activity: (any NSObjectProtocol)?
  // When the last frame came that was more than a small change, on the session's clock, noted under the screen's rule
  // alone: a still picture lets the screen sleep.
  private var lastFrame: Duration?
  // This session's turn at fetching, which its offers go up with.
  private var fetching: Fetches.Session?
  private var silences = SilenceLog()
  private var stall = StallRule()
  private var refresh = RefreshRule()
  // Whether the link stayed silent past every standby and was given up, or a standby took over from it.
  private var givenUp = false
  // The standby that took over, once one has: never overtaken by giving up, and never lost however the session ends.
  private var inHand: Link?
  // When the Mac let this one in, on the session's clock.
  private var admittedAt: Duration?
  // The shared Mac's routes, as kept with it when it let this one in and as it told since, where a standby is dialled
  // too without waiting on the Keychain.
  private var routes: [TailnetRoute] = []

  /// Creates a session, not yet connected.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - name: This Mac's name.
  ///   - store: The paired Macs, where the Mac is remembered once in.
  ///   - copied: Called with text copied on the shared Mac, on no particular thread.
  ///   - offered: Called with files or a picture copied on the shared Mac, offered as this Mac let go, and the
  ///     session's turn at fetching, on no particular thread.
  ///   - dragged: Called with the files a drag on the shared Mac carries, offered as the pointer left the picture with
  ///     the press that began it, and the session's turn at fetching, on no particular thread.
  ///   - pointerShape: Called with the shared Mac's pointer's shape, on no particular thread, for a viewer that draws
  ///     the pointer itself; none is told unless given, as a Mac's own pointer shows over its picture.
  ///   - focus: Called with where the shared Mac's focus is, on no particular thread, for a viewer that asks for it
  ///     with ``wantFocus(_:)``; none is told unless given.
  ///   - refused: Called with each system action the shared Mac couldn't carry out, on no particular thread.
  ///   - transfers: The visit's dropped files, sent on this session's link while it lasts.
  ///   - fetches: The visit's fetches of what the shared Mac offers, made on this session's link while it lasts.
  ///   - dial: How the Mac is reached; directly unless said.
  ///   - awake: What it keeps awake while the Mac shows.
  ///   - report: Called as the connection moves on, on no particular thread.
  public init(
    identity: Identity,
    name: String,
    store: PairedMacsStore,
    copied: @escaping @Sendable (ClipboardText) -> Void,
    offered: @escaping @Sendable (FilesOffered, Fetches.Session) -> Void = { _, _ in },
    dragged: @escaping @Sendable (DragOffered, Fetches.Session) -> Void = { _, _ in },
    pointerShape: (@Sendable (PointerShape) -> Void)? = nil,
    focus: (@Sendable (Focus) -> Void)? = nil,
    refused: @escaping @Sendable (SystemAction) -> Void = { _ in },
    transfers: Transfers? = nil,
    fetches: Fetches? = nil,
    dial: @escaping Dial = dialDirectly,
    awake: AwakeRule,
    report: @escaping @Sendable (ViewerState) -> Void
  ) {
    self.init(
      identity: identity,
      name: name,
      store: store,
      clock: ContinuousClock(),
      copied: copied,
      offered: offered,
      dragged: dragged,
      pointerShape: pointerShape,
      focus: focus,
      refused: refused,
      transfers: transfers,
      fetches: fetches,
      awake: awake,
      report: report,
      dial: dial
    )
  }

  init(
    identity: Identity,
    name: String,
    store: PairedMacsStore,
    clock: any Clock<Duration>,
    copied: @escaping @Sendable (ClipboardText) -> Void,
    offered: @escaping @Sendable (FilesOffered, Fetches.Session) -> Void = { _, _ in },
    dragged: @escaping @Sendable (DragOffered, Fetches.Session) -> Void = { _, _ in },
    pointerShape: (@Sendable (PointerShape) -> Void)? = nil,
    focus: (@Sendable (Focus) -> Void)? = nil,
    refused: @escaping @Sendable (SystemAction) -> Void = { _ in },
    transfers: Transfers? = nil,
    fetches: Fetches? = nil,
    awake: AwakeRule,
    report: @escaping @Sendable (ViewerState) -> Void,
    dial: @escaping Dial
  ) {
    self.identity = identity
    self.name = name
    self.store = store
    self.clock = clock
    elapsed = clock.elapsed()
    self.report = report
    self.copied = copied
    self.offered = offered
    self.dragged = dragged
    self.pointerShape = pointerShape
    self.focus = focus
    self.refused = refused
    self.transfers = transfers
    self.fetches = fetches
    self.dial = dial
    self.awake = awake
    wakefulness = Wakefulness(pictureVisible: true, rule: awake)
    (tellings, asked) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    (sights, sighted) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    (healthAsks, askHealth) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    (routeLists, heardRoutes) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// Connects and stays connected until cancelled, the link ends, or it hands over to a standby link.
  ///
  /// - Parameters:
  ///   - address: The Mac's host name or address.
  ///   - macName: What the person calls it.
  ///   - key: The key paired with that address, or nil; nil still pins a key paired at exactly this address since, as
  ///     on a reconnect in the visit that paired.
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
    invite: Invite? = nil,
    over standby: Link? = nil,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async -> SessionEnd {
    report(.connecting)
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
      do throws(LinkError) {
        link = try await reach(address, called: macName, expecting: pinned, routes: routes, within: LinkDialer.limit)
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
    // How long the link answered once in: a session that only went silent lasted nothing.
    let inFor = admittedAt.map { lastReply - $0 }
    let end: SessionEnd
    if let next = inHand, let inFor, watching?.ended != true {
      // A standby in hand takes over even when another task ended the session first; only a goodbye, a Stop or the
      // like there, ends the visit instead.
      end = .handedOver(next, inFor: inFor)
    } else {
      inHand?.discard()
      end =
        switch (visited, inFor) {
        case (.failure(.closed), let inFor?) where givenUp: .givenUp(inFor: inFor)
        case (.failure(let error), _): .ended(error, inFor: inFor)
        case (.success, _): .ended(.closed, inFor: inFor)
        }
    }
    // Every lane has stopped. A link the other Mac ended is kept; one this Mac ended, gave up or handed over goes as
    // this returns, which tells the other Mac as soon as a packet gets through.
    let handedOver = if case .handedOver = end { true } else { false }
    link.letGo(endedHere: (Task.isCancelled || givenUp || handedOver) && !link.hasEnded)
    return end
  }

  // Gets in on the link, pairing the first time, and shows the Mac until the link ends; returns the standby it handed
  // over to, if it did.
  private func visit(
    _ link: Link,
    at address: String,
    called macName: String,
    invite: Invite?,
    afterHandover: Bool,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async throws(LinkError) -> Link? {
    // A key paired either way was checked by the person with a code, so a Mac that says it is paired with this one is
    // taken at its word only for a key this one knows, whichever Mac opened which.
    let stored = await store.mac(with: link.peer)
    let known = stored != nil
    let report = report
    let clock = clock
    let hostName = try await Admission.enter(
      link,
      calling: macName,
      as: name,
      knowsMac: known,
      invite: invite,
      asking: { report(.asking) },
      pause: { try await clock.sleep(for: $0) },
      confirm: { code in
        report(.comparing(code))
        return await confirm(code)
      }
    )
    // A Mac opened at one of its routes, as away from its network, is still remembered where it was, so its own
    // network's name isn't lost.
    let kept = stored.flatMap { mac in mac.routes.contains { $0.matches(address) } ? mac.address : nil } ?? address
    try await store.remember(PairedMac(name: hostName, address: kept, key: link.peer, mayConnectHere: false))
    routes = stored?.routes ?? invite?.route.map { [$0] } ?? []
    Log.viewing.notice("Connected")
    if afterHandover {
      // Anything queued before was meant for the silent link or typed over the paused picture, and goes nowhere.
      outbox.replaceWaiting(with: .letGo(LetGo()))
    }
    return try await run(link, name: hostName) { limit async throws(LinkError) in
      try await self.reach(address, called: macName, expecting: link.peer, routes: self.routes, within: limit)
    }
  }

  // Dials the Mac at `address`, and at its route a head start later, so one that left this network is still reached. A
  // dial with no key is given no routes and never raced, as the first to answer would be the one paired; a scanned
  // Mac's dial has the code's key, so it is raced before it is paired.
  private func reach(
    _ address: String,
    called macName: String,
    expecting key: KeyHash?,
    routes: [TailnetRoute],
    within limit: Duration
  ) async throws(LinkError) -> Link {
    let addresses = ReachOrder.addresses(asked: address, routes: routes)
    let dial = dial
    let identity = identity
    guard addresses.count > 1 else {
      return try await dial(address, macName, identity, key, limit)
    }
    let clock = clock
    return try await LinkDialer.race(
      addresses,
      within: limit,
      pause: { try await clock.sleep(for: $0) },
      dial: { address, left async throws(LinkError) in try await dial(address, macName, identity, key, left) },
      lost: { $0.discard() }
    )
  }

  /// Draws the picture into a sink, such as a window's renderer; its owner then says its size with ``resize(_:)``.
  ///
  /// - Parameter renderer: Where pictures are drawn.
  public func show(with renderer: PictureSink) async {
    await playback.use(renderer)
  }

  /// Draws the newest picture again, as once the front end lets its generation through to the screen.
  public nonisolated func redraw() async {
    await playback.redraw()
  }

  /// Sends the person's input to the shared Mac, in order, on the input lane with the acknowledgements, stamped with
  /// when it was queued, so the shared Mac can drop what waited out a stall; a pointer move still waiting is replaced
  /// by a newer one.
  ///
  /// - Parameter input: A key, pointer, click, scroll or let go.
  public nonisolated func send(_ input: InputMessage) {
    outbox.put(input.stamped(HostTime.now()))
  }

  /// The person asked for the picture again after it stopped: the window says it is connecting until the picture
  /// starts or stops again, so the button never looks dead. The window then sends its size, which restarts it there.
  public func retryPicture() {
    watching?.retry()
    publish()
  }

  /// The window's size changed; the newest size is sent, in order.
  ///
  /// - Parameter viewport: The display and the pixels the window now shows it in.
  public nonisolated func resize(_ viewport: Viewport) {
    telling.withLock { $0.viewport = viewport }
    asked.yield()
  }

  /// Asks the shared Mac for at most this many new pictures a second from now on, as when this device runs warm or
  /// saves energy. The newest stands, and a capped session says so before its first viewport, so the Mac's picture
  /// starts capped. A session never given a cap tells the Mac none.
  ///
  /// - Parameter cap: The most new pictures a second; 60 is no cap at all.
  public nonisolated func cap(_ cap: FrameCap) {
    telling.withLock { $0.cap = cap }
    asked.yield()
  }

  /// Asks the shared Mac for where its focus is, or stops asking, as while the person controls it from a device whose
  /// on-screen keyboard follows the Mac's text fields. The newest stands, and a session that wants it says so before
  /// its first viewport. A session never asked tells the Mac nothing.
  ///
  /// - Parameter wanted: True to ask, false to stop.
  public nonisolated func wantFocus(_ wanted: Bool) {
    telling.withLock { $0.focus = wanted }
    asked.yield()
  }

  /// Lets the screen sleep once the picture has been still this long, from the next time the screen is judged: only
  /// under ``AwakeRule/screen(quietAfter:)``, in place of the rule's own time. Under the activities it changes nothing.
  ///
  /// - Parameter quiet: How long a still picture keeps the screen lit.
  public nonisolated func sleepScreen(after quiet: Duration) {
    screenQuiet.withLock { $0 = quiet }
  }

  /// Whether the stats show, so they are summarised only then.
  ///
  /// - Parameter shown: Whether they show.
  public nonisolated func showStats(_ shown: Bool) {
    showing.withLock { $0.stats = shown }
  }

  /// Whether the window can be seen: while it is minimised or covered, frames are decoded but not drawn and this Mac's
  /// display may sleep, and once it is back the newest one is drawn.
  ///
  /// - Parameter visible: Whether it can be seen.
  public nonisolated func showPicture(_ visible: Bool) {
    let was = showing.withLock { showing in
      defer { showing.picture = visible }
      return showing.picture
    }
    if visible != was {
      sighted.yield(visible)
    }
  }

  /// The viewer is leaving: frames that still come while its link winds down are dropped as they arrive, never decoded
  /// or drawn, and none asks for a key frame, as a device that left for the background may have no decoder to give.
  public nonisolated func stopPicture() {
    showing.withLock { $0.decodes = false }
  }

  /// What counts the data the link the session runs on carries, from its dial to its end and after: nil until the Mac
  /// lets this one in.
  public nonisolated var tally: LinkTally? {
    counting.withLock { $0 }
  }

  /// The session once let in.
  ///
  /// - Parameters:
  ///   - link: The link.
  ///   - name: The shared Mac's name.
  ///   - standby: Dials a standby link while this one is silent; none is dialled when nil.
  /// - Returns: The standby that took over from a silent link, or nil when cancelled.
  /// - Throws: ``LinkError/closed`` when the link ends or is given up, ``LinkError/garbled`` when the shared Mac sends
  ///   what only a viewer may.
  func run(_ link: Link, name: String, standby: Standby? = nil) async throws(LinkError) -> Link? {
    stayAwake()
    defer { letSleep() }
    // Silence counts from here, not from pairing, which may take the person a while.
    admittedAt = elapsed()
    lastReply = elapsed()
    watching = Watching(name: name, key: link.peer, interface: link.interface)
    counting.withLock { $0 = link.tally }
    publish()
    let (frames, decode) = AsyncStream<(Frame, FrameRecord)>.makeStream()
    let (shown, show) = AsyncStream<(FrameRecord, UInt64, UInt64)>.makeStream()
    let (standbysWanted, wantStandby) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let backlog = FrameBacklog()
    let outbox = outbox
    let tellings = tellings
    let sights = sights
    let playback = playback
    let arrivals = arrivals
    let clock = clock
    let transfers = transfers
    let fetches = fetches
    let healthAsks = healthAsks
    let askHealth = askHealth
    let routeLists = routeLists
    let store = store
    do {
      return try await withThrowingTaskGroup(of: Link?.self) { group in
        // Every task but the standby's ends the session only by throwing.
        func add(_ work: @escaping @Sendable () async throws -> Void) {
          group.addTask {
            try await work()
            return nil
          }
        }
        add { try await self.control(link) }
        if let transfers {
          add { await transfers.serve(link) }
        }
        if let fetches {
          let session = fetches.begin()
          fetching = session
          add { await fetches.serve(link, as: session) }
        }
        add { try await Self.probe(link, every: clock) }
        add {
          for await routes in routeLists {
            do throws(LinkError) {
              try await store.keepRoutes(routes.list, for: link.peer)
            } catch {
              let reason = String(describing: error)
              Log.viewing.error("The shared Mac's routes couldn't be kept: \(reason, privacy: .public)")
            }
          }
        }
        add {
          try await Self.receive(link, acknowledge: { outbox.put(.frameAck($0)) }) { frame in
            arrivals.arrived(at: HostTime.now())
            backlog.arrived()
            decode.yield(frame)
          }
        }
        add {
          while let message = await outbox.next() {
            try await link.input.send(message)
          }
        }
        add {
          for await (frame, record) in frames {
            let newest = backlog.take()
            if !newest {
              arrivals.skipped()
            }
            try await self.show(frame, record, newest: newest, on: link) { decoded, presented in
              show.yield((record, decoded, presented))
            }
          }
        }
        add {
          for await (record, decoded, presented) in shown {
            await self.record(record, decoded: decoded, presented: presented)
          }
        }
        add {
          for await _ in tellings {
            try await self.tell(link)
          }
        }
        add {
          var ticks = 0
          while (try? await clock.sleep(for: Self.statsInterval)) != nil {
            await self.publishStats()
            ticks += 1
            askHealth.yield(ticks.isMultiple(of: Self.healthEvery))
          }
        }
        add {
          // One read at a time: a report that never comes holds the connection until Network answers, so reads asked
          // meanwhile are skipped rather than piled up, the newest kept.
          for await logged in healthAsks {
            await self.read(await link.health(), logged: logged)
          }
        }
        add {
          while (try? await clock.sleep(for: Self.silenceCheck)) != nil {
            switch await self.checkSilence() {
            case .wait:
              break
            case .dialStandby:
              wantStandby.yield()
            case .giveUp:
              await self.giveUp()
              // What QUIC believed of the link given up: after five seconds of silence, a moment more costs nothing.
              await Self.logHealth(of: link)
              throw LinkError.closed
            }
          }
        }
        if let standby {
          group.addTask { await self.standbys(standby, wanted: standbysWanted) }
        }
        add {
          for await visible in sights {
            await self.pictureSeen(visible)
            // Frames go on being decoded while hidden, so the newest is here: drawing it again is enough. A session
            // whose first frames came while the window was hidden shows its picture now it is drawn.
            if visible, await playback.redraw() {
              await self.pictureDrawn()
            }
          }
        }
        defer { group.cancelAll() }
        for try await next in group {
          if let next {
            return next
          }
        }
        return nil
      }
    } catch let error as LinkError {
      endSilence(.ended)
      Log.viewing.notice("Ended: \(String(describing: error), privacy: .public)")
      throw error
    } catch {
      endSilence(.ended)
      Log.viewing.notice("Ended")
      throw .closed
    }
  }

  // Tells the shared Mac what waits to be told: the cap and whether focus is wanted first, each when it isn't what the
  // Mac holds, then the viewport, if a new one waits.
  private func tell(_ link: Link) async throws(LinkError) {
    let (viewport, cap, focus) = telling.withLock { telling in
      defer { telling.viewport = nil }
      return telling
    }
    if let cap, cap != capTold {
      capTold = cap
      try await link.control.send(.frameCap(cap))
    }
    if let focus, focus != focusTold {
      focusTold = focus
      try await link.control.send(.focusWanted(FocusWanted(focus)))
    }
    if let viewport {
      await playback.redraw()
      try await link.control.send(.viewport(viewport))
    }
  }

  // Dials a standby each time the silence check asks, one at a time; returns the first that takes over.
  private func standbys(_ standby: Standby, wanted: AsyncStream<Void>) async -> Link? {
    for await _ in wanted where !Task.isCancelled {
      let dialled = await Result { () async throws(LinkError) in try await standby(StallRule.standbyLimit) }
      if let next = takesOver(dialled) {
        return next
      }
    }
    return nil
  }

  // A standby that connected takes over while the link is still silent, and is let go once the link answered again or
  // the session is ending anyway.
  private func takesOver(_ dialled: Result<Link, LinkError>) -> Link? {
    let silentFor = elapsed() - lastReply
    switch dialled {
    case .success(let next):
      let silent = stall.connected(silentFor: silentFor)
      guard silent, !givenUp, !Task.isCancelled else {
        if !silent {
          Log.viewing.notice("A standby connected after the link answered again, and is let go")
        }
        next.discard()
        return nil
      }
      inHand = next
      let after = silentFor / .milliseconds(1)
      Log.viewing.notice("A standby took over after \(Int(after), privacy: .public) ms of silence")
      endSilence(.handedOver)
      return next
    case .failure(let error):
      stall.failed()
      Log.viewing.notice("A standby didn't connect: \(String(describing: error), privacy: .public)")
      return nil
    }
  }

  // A reading of the link: logged with what the link carried when asked, and judged by the refresh rule, whose finding
  // is only logged for now.
  private func read(_ health: LinkHealth?, logged: Bool) {
    if logged, let health, let tally {
      Log.viewing.notice("Link: \(health.logLine, privacy: .public); \(tally.logLine, privacy: .public)")
    }
    if refresh.read(health, at: elapsed()), let health {
      Log.viewing.notice("The link looks poisoned, a refresh would go now: \(health.logLine, privacy: .public)")
    }
  }

  private static func logHealth(of link: Link) async {
    if let health = await link.health() {
      Log.viewing.notice("Link: \(health.logLine, privacy: .public); \(link.tally.logLine, privacy: .public)")
    }
  }

  // The link stayed silent past every standby: it is given up, and closed from here.
  private func giveUp() {
    Log.viewing.notice("No reply for \(StallRule.givenUpAfter, privacy: .public); the link is given up")
    endSilence(.gaveUp)
  }

  private func control(_ link: Link) async throws(LinkError) {
    while true {
      let message = try await link.control.receive()
      guard message.sender != .viewer else {
        throw .garbled
      }
      switch message {
      case .clockReply(let reply):
        let now = elapsed()
        if let line = silences.replied(after: lastReply, at: now, arrived: arrivals.total) {
          Log.viewing.notice("\(line, privacy: .public)")
          askHealth.yield(true)
        }
        lastReply = now
        watching?.silent = false
        let sample = ClockSample(reply, back: HostTime.now())
        clocks.add(sample)
        transfers?.heard(sample.roundTrip, at: sample.back)
        // Shown only in the stats: while they are hidden it changes nothing on screen, so it isn't published.
        if showing.withLock({ $0.stats }) {
          watching?.roundTrip = clocks.roundTrip.map(Self.wholeMilliseconds)
        }
      case .clockProbe(let probe):
        // The shared Mac times the path with these for its pacing: answered at once, from this reader.
        let received = HostTime.now()
        let reply = ClockReply(answering: probe, received: received, replied: HostTime.now())
        try await link.control.send(.clockReply(reply))
        continue
      case .displays(let displays):
        watching?.describe(displays)
      case .notice(.ended):
        // Stopped there: shown at once, and the visit ends rather than connecting again.
        watching?.note(.ended)
        publish()
        throw .closed
      case .notice(let notice):
        watching?.note(notice)
      case .streamStarted(let started):
        watching?.pictureStarted(started)
      case .clipboard(let text):
        copied(text)
      case .filesOffered(let files):
        if let fetching {
          offered(files, fetching)
        }
      case .dragOffered(let drag):
        if let fetching {
          dragged(drag, fetching)
        }
      case .routes(let routes):
        self.routes = routes.list
        heardRoutes.yield(routes)
        continue
      // Told on their own, so a shape changing never reports the session again.
      case .pointerShape(let shape):
        pointerShape?(shape)
        continue
      case .actionOff(let off):
        refused(off.action)
        continue
      case .focus(let focus):
        self.focus?(focus)
        continue
      // Pairing ends before the session starts, and what only a viewer sends was refused above.
      case .hello, .welcome, .pairCommit, .pairValue, .pairReveal, .pairResult, .pairInvite, .inviteSpent, .viewport,
        .keyFrameRequest, .frameCap, .beat, .focusWanted:
        break
      }
      publish()
    }
  }

  // The round trip as shown: in whole milliseconds, so a clock reply every 50 ms changes it only when it moves.
  private static func wholeMilliseconds(_ duration: Duration) -> Duration {
    let milliseconds = duration / .milliseconds(1)
    return .milliseconds(milliseconds.rounded())
  }

  private static func probe(_ link: Link, every clock: any Clock<Duration>) async throws(LinkError) {
    var id: UInt32 = 0
    repeat {
      id &+= 1
      try await link.control.send(.clockProbe(ClockProbe(id: id, sent: HostTime.now())))
    } while (try? await clock.sleep(for: probeInterval)) != nil
  }

  // Each frame is acknowledged the moment it arrives, so the shared Mac's window opens after a trip each way and not
  // after decoding and drawing; decoding runs in its own task, so arrival times are never held up by it.
  private static func receive(
    _ link: Link,
    acknowledge: @escaping @Sendable (FrameAck) -> Void,
    decode: @escaping @Sendable ((Frame, FrameRecord)) -> Void
  ) async throws(LinkError) {
    while true {
      let frame = try await link.video.receive()
      let received = HostTime.now()
      acknowledge(FrameAck(id: frame.id, received: received))
      decode((frame, FrameRecord(frame, received: received)))
    }
  }

  // A frame that doesn't decode asks for a key frame, and this Mac gives up on a stream whose key frames keep failing,
  // as `KeyFrameTries` decides. A frame with newer ones waiting is decoded, not drawn.
  private func show(
    _ frame: Frame,
    _ record: FrameRecord,
    newest: Bool,
    on link: Link,
    shown: @escaping @Sendable (UInt64, UInt64) -> Void
  ) async throws(LinkError) {
    guard showing.withLock({ $0.decodes }) else {
      return
    }
    let isKey = frame.flags.contains(.keyFrame)
    if awake.watchesFrames, SmallChange.keepsScreenLit(bytes: record.bytes) {
      lastFrame = elapsed()
    }
    tries.arrived(frame.generation)
    let draws = newest && showing.withLock { $0.picture } && tries.draws(isKey: isKey)
    if await playback.present(frame, draws: draws, shown: shown) {
      tries.decoded(isKey: isKey)
      if draws {
        pictureDrawn()
      }
      if isKey, watching?.cantDecode == true {
        watching?.pictureDecoded()
        publish()
      }
      return
    }
    switch tries.failed(isKey: isKey) {
    case .wait:
      break
    case .ask:
      try await link.control.send(.keyFrameRequest(KeyFrameRequest(generation: frame.generation)))
    case .giveUp:
      watching?.couldntDecode()
      publish()
    }
  }

  private func record(_ record: FrameRecord, decoded: UInt64, presented: UInt64) {
    if let offset = clocks.offset {
      stats.add(FrameTiming(record, decoded: decoded, presented: presented, offset: offset))
    }
  }

  // While the other Mac shows here, this device stays awake as `Wakefulness` says for whether the picture can be seen.
  // A change of sight that comes before the task that follows them waits in their stream, newest kept, and is applied
  // then; one applied twice changes nothing. A rule that holds no activity holds none.
  private func stayAwake() {
    wakefulness = Wakefulness(pictureVisible: showing.withLock { $0.picture }, rule: awake)
    activity = wakefulness.options.isEmpty ? nil : Self.hold(wakefulness.options)
  }

  // The new activity begins before the old one ends, so this Mac is never let go between them.
  private func pictureSeen(_ visible: Bool) {
    guard let held = activity, let options = wakefulness.picture(visible: visible) else {
      return
    }
    activity = Self.hold(options)
    ProcessInfo.processInfo.endActivity(held)
  }

  private func letSleep() {
    if let activity {
      ProcessInfo.processInfo.endActivity(activity)
    }
    activity = nil
  }

  private static func hold(_ options: ProcessInfo.ActivityOptions) -> any NSObjectProtocol {
    ProcessInfo.processInfo.beginActivity(options: options, reason: "Showing another Mac")
  }

  // A frame of this session reached the window: from now on it shows the picture rather than Connecting.
  private func pictureDrawn() {
    guard watching?.pictureShown == false else {
      return
    }
    watching?.pictureShown = true
    publish()
  }

  // What the silence calls for now, as ``StallRule`` says. A silence noticed now is logged with what QUIC believes of
  // the path.
  private func checkSilence() -> StallRule.Step {
    let now = elapsed()
    let quiet = now - lastReply
    guard inHand == nil else {
      // A standby in hand is never overtaken by giving the link up.
      return .wait
    }
    let silent = StallRule.pauses(silentFor: quiet)
    if watching?.silent != silent {
      watching?.silent = silent
      publish()
    }
    if let line = silences.checked(lastReply: lastReply, at: now) {
      Log.viewing.notice("\(line, privacy: .public)")
      askHealth.yield(true)
    }
    let step = stall.check(silentFor: quiet, at: now)
    if step == .giveUp {
      // In this same turn, so a standby connecting meanwhile can't take over a link already given up.
      givenUp = true
    }
    return step
  }

  // The silence open as the session ends, if one is, is logged with how it ended.
  private func endSilence(_ outcome: SilenceLog.Outcome) {
    if let line = silences.ended(since: lastReply, at: elapsed(), arrived: arrivals.total, outcome) {
      Log.viewing.notice("\(line, privacy: .public)")
    }
  }

  // Every second the picture's stats are worked out and logged, at notice so the log keeps them on disk, and how a
  // session went can be read from either Mac's log afterwards; they are shown, and so published, only while the
  // overlay is on. Whether the screen should stay awake is judged on the same tick, and published when it flips.
  private func publishStats() {
    let summary = stats.summary(at: HostTime.now())
    if let summary, summary.framesPerSecond > 0 {
      Log.picture.notice("Shown: \(summary.logLine, privacy: .public)")
    }
    if let line = arrivals.line() {
      Log.picture.notice("Arrived: \(line, privacy: .public)")
    }
    let shown = showing.withLock { $0 }
    let flipped = awake.watchesFrames && screenAwakeFlipped(pictureVisible: shown.picture)
    guard shown.stats || flipped else {
      return
    }
    if shown.stats {
      watching?.stats = summary
    }
    publish()
  }

  // Whether the screen should stay lit changed since the last tick, as the rule says from the last frame's time, with
  // the quiet time the app gave, if it gave one.
  private func screenAwakeFlipped(pictureVisible: Bool) -> Bool {
    let rule = awake.quiet(after: screenQuiet.withLock { $0 })
    let now = rule.screenAwake(pictureVisible: pictureVisible, sinceFrame: lastFrame.map { elapsed() - $0 })
    guard let was = watching?.screenAwake, was != now else {
      return false
    }
    watching?.screenAwake = now
    return true
  }

  // Only a change is reported, so a clock reply every 50 ms doesn't redraw the app.
  private func publish() {
    guard let watching, watching != published else {
      return
    }
    published = watching
    report(.connected(watching))
  }
}
