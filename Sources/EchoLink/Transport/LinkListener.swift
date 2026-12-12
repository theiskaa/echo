import Network

/// The shared Mac's side: listens on Echo's port and hands each connection on as a ``Link`` once its three lanes are
/// open. Any key may reach the hello; `Admission` decides who gets in.
public struct LinkListener: Sendable {
  private let identity: Identity
  private let advert: Advert?
  private let port: UInt16
  private let pace: DoorPace
  private let pause: @Sendable (Duration) async throws -> Void
  private let elapsed: @Sendable () -> Duration

  /// Creates a listener on Echo's port, on the system's clock.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - advert: How it shows itself on the local network, if at all.
  public init(identity: Identity, advert: Advert?) {
    self.init(identity: identity, advert: advert, clock: ContinuousClock())
  }

  /// Creates a listener on Echo's port.
  ///
  /// - Parameters:
  ///   - identity: This Mac's certificate.
  ///   - advert: How it shows itself on the local network, if at all.
  ///   - clock: The clock a connection's time to open its lanes, and the door's pace, are counted on.
  public init(identity: Identity, advert: Advert?, clock: some Clock<Duration>) {
    self.init(identity: identity, advert: advert, port: LinkParameters.port, pace: DoorPace(), clock: clock)
  }

  // The same, on another port, as a test listens beside a running Echo, with the door's pace it asks for.
  init(identity: Identity, advert: Advert?, port: UInt16, pace: DoorPace, clock: some Clock<Duration>) {
    self.identity = identity
    self.advert = advert
    self.port = port
    self.pace = pace
    pause = { try await clock.sleep(for: $0) }
    elapsed = clock.elapsed()
  }

  /// Listens until cancelled, running `session` for each connection; a connection is done with once `session` returns.
  ///
  /// - Parameter session: The work for one connected Mac.
  /// - Throws: ``LinkError/cantListen`` when the port can't be listened on, ``LinkError/closed`` once cancelled.
  public func run(_ session: @escaping @Sendable (Link) async -> Void) async throws(LinkError) {
    do {
      let bonjour = advert.map { advert in
        BonjourListenerProvider(
          name: advert.name,
          type: Advert.type,
          txtRecord: NWTXTRecord([Advert.hostKey: advert.host])
        )
      }
      let listener = try NetworkListener<QUIC>(
        for: bonjour,
        using: LinkParameters.parameters(identity) { _ in true }
          .localPort(NWEndpoint.Port(integerLiteral: port))
      )
      // Network counts the limit down itself as it takes each connection and takes none at zero, holding those that
      // arrive (macOS 27, loopback); the door sets it again as places are taken and come back.
      listener.newConnectionLimit = pace.free(at: elapsed())
      let doorway = Doorway(pace: pace, now: elapsed) { listener.newConnectionLimit = $0 }
      try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { [pause] in
          try await listener.run { connection in
            await Self.serve(connection, local: identity.keyHash, doorway: doorway, pause: pause, session)
          }
        }
        group.addTask { [pause] in
          await doorway.reopening(pause: pause)
        }
        defer { group.cancelAll() }
        try await group.next()
      }
    } catch {
      guard !Task.isCancelled else {
        throw .closed
      }
      Log.link.error("Can't listen: \(String(describing: error), privacy: .public)")
      throw .cantListen
    }
  }

  // A connection that hasn't opened all three lanes in time is dropped, so a half-open one holds nothing; one whose
  // session ended is let go as soon as Network is done with it, not when the time is up, and one turned away at the
  // door at once, for a crowd behind it. Every way out ends in an error that only means the connection is over, which
  // is the normal end of a session. Network isn't done with one whose session ended until the listener stops: its
  // `inboundStreams` went on after a handler threw and after the viewer hung up (macOS 27, loopback), so such a
  // connection waits here, at the door too when it was never let in, until it is turned away.
  private static func serve(
    _ connection: NetworkConnection<QUIC>,
    local: KeyHash,
    doorway: Doorway,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    _ session: @escaping @Sendable (Link) async -> Void
  ) async {
    // Kept for good, as its lanes are. Network's own handlers hold the connection too, and once ours are gone their
    // release can be its last copy: its deinit then cancels its group from inside the group's cleanup, under the lock
    // that cleanup holds, and macOS 26.2 stops the process (2026-12-05, and 2026-12-09 on a viewer's probe that hung
    // up as its lanes opened, let go at the lane limit). It is still cancelled as `serve` returns.
    EndedConnections.keep(connection)
    let turnedAway = Ending()
    let ticket = doorway.enter { turnedAway.finish() }
    defer { doorway.leave(ticket) }
    let ending = Ending()
    _ = connection.onStateUpdate { _, state in
      LinkParameters.report(state, to: ending)
    }
    let taken = Taken(
      connection,
      local: local,
      ending: ending,
      cleared: { doorway.letIn(ticket) },
      health: { await LinkHealth.read(connection, pause: pause) }
    )
    await attend(taken.arrivals, turnedAway: turnedAway, pause: pause) {
      try await taken.lanes(session)
    }
  }

  /// Waits on one connection until it is over: its lanes ended, its time to open them ran out, or it was turned away
  /// at the door. Generic over the stream, so the rules are tested without a connection.
  ///
  /// - Parameters:
  ///   - arrivals: The connection's lanes as they come.
  ///   - turnedAway: Fires when the door turns the connection away.
  ///   - pause: The clock's sleep.
  ///   - lanes: Takes the connection's streams and runs its session; it ends, throwing, as the connection does.
  static func attend<Stream: Sendable>(
    _ arrivals: LaneArrivals<Stream>,
    turnedAway: Ending,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    lanes: @escaping @Sendable () async throws -> Void
  ) async {
    try? await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask {
        try await lanes()
      }
      group.addTask {
        try await pause(LinkParameters.laneLimit)
        if await arrivals.timeUp() {
          throw LinkError.closed
        }
      }
      group.addTask {
        await turnedAway.wait()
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
