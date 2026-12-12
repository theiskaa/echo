import Network

/// The shared Mac's side: listens on Echo's port and hands each connection on as a ``Link`` once its three lanes are
/// open. Any key may reach the hello; `Admission` decides who gets in, and a key that isn't paired waits at the door
/// meanwhile (`DoorVisit`).
public struct LinkListener: Sendable {
  private let identity: Identity
  private let advert: Advert?
  private let port: UInt16
  private let paired: @Sendable (KeyHash) async -> Bool
  private let pace: DoorPace<DoorAddress>
  private let kept: KeptParts
  private let pause: @Sendable (Duration) async throws -> Void
  private let elapsed: @Sendable () -> Duration
  /// Fires once Network was told to take no new connection, as this Mac keeps too much.
  let tookLast = Ending()

  /// Creates a listener on Echo's port, on the system's clock.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - advert: How it shows itself on the local network, if at all.
  ///   - paired: Whether a key is paired here, so its connections never wait at the door; none unless said.
  public init(identity: Identity, advert: Advert?, paired: @escaping @Sendable (KeyHash) async -> Bool = { _ in false })
  {
    self.init(identity: identity, advert: advert, paired: paired, clock: ContinuousClock())
  }

  /// Creates a listener on Echo's port.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - advert: How it shows itself on the local network, if at all.
  ///   - paired: Whether a key is paired here, so its connections never wait at the door; none unless said.
  ///   - clock: The clock a connection's time to open its lanes, and the door's pace, are counted on.
  public init(
    identity: Identity,
    advert: Advert?,
    paired: @escaping @Sendable (KeyHash) async -> Bool = { _ in false },
    clock: some Clock<Duration>
  ) {
    self.init(
      identity: identity,
      advert: advert,
      port: LinkParameters.port,
      paired: paired,
      pace: DoorPace(),
      kept: EndedConnections.kept,
      clock: clock
    )
  }

  // The same, on another port, as a test listens beside a running Echo, with the door's pace and the keeping it asks
  // for.
  init(
    identity: Identity,
    advert: Advert?,
    port: UInt16,
    paired: @escaping @Sendable (KeyHash) async -> Bool,
    pace: DoorPace<DoorAddress>,
    kept: KeptParts,
    clock: some Clock<Duration>
  ) {
    self.identity = identity
    self.advert = advert
    self.port = port
    self.paired = paired
    self.pace = pace
    self.kept = kept
    pause = { try await clock.sleep(for: $0) }
    elapsed = clock.elapsed()
  }

  /// Listens until cancelled, running `session` for each connection; a connection is done with once `session` returns.
  ///
  /// - Parameter session: The work for one connected Mac.
  /// - Throws: ``LinkError/cantListen`` when the port can't be listened on, ``LinkError/overfull`` once this Mac keeps
  ///   too much of what connections left (`EndedConnections`) and the sessions running then are over,
  ///   ``LinkError/closed`` once cancelled.
  public func run(_ session: @escaping @Sendable (Link) async -> Void) async throws(LinkError) {
    guard !Task.isCancelled else {
      throw .closed
    }
    guard !kept.filled.hasEnded else {
      throw .overfull
    }
    let listener: NetworkListener<QUIC>
    do {
      listener = try NetworkListener<QUIC>(
        for: advert.map { advert in
          BonjourListenerProvider(
            name: advert.name,
            type: Advert.type,
            txtRecord: NWTXTRecord([Advert.hostKey: advert.host])
          )
        },
        using: LinkParameters.parameters(identity) { _ in true }
          .localPort(NWEndpoint.Port(integerLiteral: port))
      )
    } catch {
      Log.link.error("Can't listen: \(String(describing: error), privacy: .public)")
      throw .cantListen
    }
    let sessions = RunningSessions(full: kept.filled)
    // Network takes no new connection past this, and goes on with those it took.
    let stopTaking: @Sendable () -> Void = { [tookLast] in
      listener.newConnectionLimit = 0
      tookLast.finish()
    }
    try await Self.listening(until: kept.filled, sessions: sessions, stopTaking: stopTaking) {
      [identity, paired, pace, kept, pause, elapsed] in
      let door = Door(doorway: Doorway(pace: pace, now: elapsed), paired: paired, kept: kept, now: elapsed)
      try await listener.run { connection in
        await Self.serve(connection, local: identity.keyHash, door: door, pause: pause) { link in
          guard await sessions.start() else {
            return
          }
          await session(link)
          await sessions.end()
        }
      }
    }
  }

  /// Runs `listen` until it ends, which only its failing, `full` firing or the caller being cancelled ends, and says
  /// how it ended. Once `full` fires no new connection is taken and no new session starts, and it ends once the
  /// sessions running then are over, so a person viewing this Mac isn't cut off by a crowd of others.
  ///
  /// - Parameters:
  ///   - full: Fires once the shared Mac keeps too much of what connections left.
  ///   - sessions: The sessions `listen` runs.
  ///   - stopTaking: Stops `listen` taking new connections, while it goes on with those it took.
  ///   - listen: Listens.
  /// - Throws: ``LinkError/closed`` once cancelled, whether `listen` then returns or throws; ``LinkError/overfull``
  ///   once `full` fired and the sessions running then are over; ``LinkError/cantListen`` otherwise.
  static func listening(
    until full: Ending,
    sessions: RunningSessions,
    stopTaking: @escaping @Sendable () -> Void,
    _ listen: @escaping @Sendable () async throws -> Void
  ) async throws(LinkError) {
    do {
      try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { try await listen() }
        group.addTask {
          await full.wait()
          // Cancelled as listening ended for another reason: nothing to say.
          guard !Task.isCancelled else {
            return
          }
          Log.link.error("Stopped taking connections: it keeps too much of those it took")
          stopTaking()
          await sessions.finish()
          guard Task.isCancelled else {
            throw LinkError.overfull
          }
        }
        defer { group.cancelAll() }
        try await group.next()
      }
    } catch {
      guard !Task.isCancelled else {
        throw .closed
      }
      if case LinkError.overfull = error {
        Log.link.error("Stopped sharing, its sessions over")
        throw .overfull
      }
      Log.link.error("Can't listen: \(String(describing: error), privacy: .public)")
      throw .cantListen
    }
    guard Task.isCancelled else {
      Log.link.error("Stopped listening by itself")
      throw .cantListen
    }
    throw .closed
  }

  // What every connection the listener takes shares: the door, how a paired key is known, what keeps what they
  // leave, and the clock.
  private struct Door: Sendable {
    let doorway: Doorway
    let paired: @Sendable (KeyHash) async -> Bool
    let kept: KeptParts
    let now: @Sendable () -> Duration
  }

  // A connection that hasn't opened all three lanes in time is dropped, so a half-open one holds nothing, and one
  // turned away at the door is dropped at once, for a crowd behind it. Every way out ends in an error that only means
  // the connection is over, which is the normal end of a session. Network isn't done with a connection whose session
  // ended until its handler returns: its `inboundStreams` went on after a handler threw and after the viewer hung up
  // (macOS 27, loopback), so the handler returns itself once the session is over (`attend`).
  private static func serve(
    _ connection: NetworkConnection<QUIC>,
    local: KeyHash,
    door: Door,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    _ session: @escaping @Sendable (Link) async -> Void
  ) async {
    // Kept for good below macOS 27, as its lanes are. Network's own handlers hold the connection too, and once ours are
    // gone their release can be its last copy: its deinit then cancels its group from inside the group's cleanup,
    // under the lock that cleanup holds, and macOS 26.2 stops the process (2026-12-05, and 2026-12-09 on a viewer's
    // probe that hung up as its lanes opened, let go at the lane limit). It is still cancelled as `serve` returns.
    door.kept.keep(connection, weighing: EndedConnections.connection)
    // Read while the connection is still being set up: Network names the other end only in its path by then (macOS
    // 27, loopback). Only a finished handshake proves it.
    let address = DoorAddress(connection.currentPath?.remoteEndpoint)
    if address == nil, door.doorway.unnamed() {
      Log.link.notice("A connection came from an address Network didn't name; such connections share one at the door")
    }
    let visit = DoorVisit(at: door.doorway, from: address, paired: door.paired)
    let ending = Ending()
    _ = connection.onStateUpdate { _, state in
      if state == .ready {
        visit.handshook()
      }
      LinkParameters.report(state, to: ending)
    }
    let taken = Taken(
      connection,
      local: local,
      ending: ending,
      visit: visit,
      kept: door.kept,
      pause: pause,
      now: door.now
    ) {
      await LinkHealth.read(connection, pause: pause)
    }
    await attend(taken.arrivals, visit: visit, over: taken.over, ending: ending, pause: pause) {
      try await taken.lanes(session)
    }
  }

  /// Waits on one connection until it is over: its session ended, it ended before all three lanes came, its time to
  /// open them ran out, it was turned away at the door, or the listener stopped. Every task and stream it holds is let
  /// go then, unless kept for good (`EndedConnections`). The door turns a connection away only from a stream's
  /// handler, so only once its lanes were asked for, which is what ends a connection. Generic over the stream, so the
  /// rules are tested without a connection.
  ///
  /// - Parameters:
  ///   - arrivals: The connection's lanes as they come.
  ///   - visit: The connection at the door, told when it ends.
  ///   - over: Fires once the connection's session is over, or it can have none, or it must end.
  ///   - ending: Fires once the connection ends.
  ///   - pause: The clock's sleep.
  ///   - lanes: Takes the connection's streams and runs its session; Network may go on handing it streams after that.
  static func attend<Stream: Sendable>(
    _ arrivals: LaneArrivals<Stream>,
    visit: DoorVisit,
    over: Ending,
    ending: Ending,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    lanes: @escaping @Sendable () async throws -> Void
  ) async {
    defer { visit.left() }
    try? await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask {
        try await lanes()
      }
      group.addTask {
        await over.wait()
        // Cancelled as the group ends for another reason: nothing to end.
        guard Task.isCancelled else {
          throw LinkError.closed
        }
      }
      group.addTask {
        await ending.wait()
        // With all three lanes here its session runs, and ends by itself as the connection did.
        let completed = await arrivals.completed
        guard Task.isCancelled || completed else {
          throw LinkError.closed
        }
      }
      group.addTask {
        try await pause(LinkParameters.laneLimit)
        if await arrivals.timeUp() {
          throw LinkError.closed
        }
      }
      group.addTask {
        await visit.turnedAway.wait()
        // Cancelled as the group ends for another reason: nothing to end.
        guard Task.isCancelled else {
          await arrivals.finish()
          throw LinkError.closed
        }
      }
      do {
        // The first to fail ends the rest, as the body throwing cancels them; waitForAll() would wait them out first.
        while try await group.next() != nil {}
      } catch {
        // Lanes parked waiting for the session must be let go before the group can end.
        await arrivals.finish()
        throw error
      }
    }
  }
}
