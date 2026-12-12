import Network

/// The shared Mac's side: listens on Echo's port and hands each connection on as a ``Link`` once its three lanes are
/// open. Any key may reach the hello; `Admission` decides who gets in.
public struct LinkListener: Sendable {
  private let identity: Identity
  private let advert: Advert?
  private let port: UInt16
  private let pace: DoorPace<NWEndpoint.Host>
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
  init(
    identity: Identity,
    advert: Advert?,
    port: UInt16,
    pace: DoorPace<NWEndpoint.Host>,
    clock: some Clock<Duration>
  ) {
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
    try await Self.listening { [identity, advert, port, pace, pause, elapsed] in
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
      let doorway = Doorway(pace: pace, now: elapsed)
      try await listener.run { connection in
        await Self.serve(connection, local: identity.keyHash, doorway: doorway, pause: pause, session)
      }
    }
  }

  /// Runs `listen` until it ends, which only its failing or the caller being cancelled ends, and says how it ended.
  ///
  /// - Parameter listen: Listens.
  /// - Throws: ``LinkError/closed`` once cancelled, whether `listen` then returns or throws; ``LinkError/cantListen``
  ///   otherwise.
  static func listening(_ listen: () async throws -> Void) async throws(LinkError) {
    do {
      try await listen()
    } catch {
      guard !Task.isCancelled else {
        throw .closed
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

  // A connection that hasn't opened all three lanes in time is dropped, so a half-open one holds nothing, and one
  // turned away at the door is dropped at once, for a crowd behind it. Every way out ends in an error that only means
  // the connection is over, which is the normal end of a session. Network isn't done with one whose session ended
  // until the listener stops: its `inboundStreams` went on after a handler threw and after the viewer hung up (macOS
  // 27, loopback), so such a connection waits here, at the door too when it was never let in, until it is turned away
  // or the listener stops.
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
    // Read while the connection is still being set up: its handshake begins only as its streams are asked for, and
    // Network names the other end only in its path by then (macOS 27, loopback).
    let address: NWEndpoint.Host? =
      switch connection.currentPath?.remoteEndpoint {
      case .hostPort(let host, _): host
      default: nil
      }
    let ending = Ending()
    _ = connection.onStateUpdate { _, state in
      LinkParameters.report(state, to: ending)
    }
    let taken = Taken(connection, local: local, ending: ending) {
      await LinkHealth.read(connection, pause: pause)
    }
    await attend(taken.arrivals, at: doorway, from: address, pause: pause) { cleared in
      try await taken.lanes(cleared: cleared, session)
    }
  }

  /// Waits on one connection until it is over: its time to open its lanes ran out, it was turned away at the door, at
  /// once when its address has no place left, or the listener stopped. Its lanes are asked for even then, as that is
  /// what ends a connection: one turned away and never asked kept four times the memory, and was handed over again as
  /// the other Mac sent its handshake again (macOS 27, loopback). Generic over the stream, so the rules are tested
  /// without a connection.
  ///
  /// - Parameters:
  ///   - arrivals: The connection's lanes as they come.
  ///   - doorway: The door it waits at until it is let in.
  ///   - address: Where it came from, if Network said.
  ///   - pause: The clock's sleep.
  ///   - lanes: Takes the connection's streams and runs its session, which calls `cleared` once it is let in; it ends,
  ///     throwing, as the connection does.
  static func attend<Stream: Sendable>(
    _ arrivals: LaneArrivals<Stream>,
    at doorway: Doorway,
    from address: NWEndpoint.Host?,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    lanes: @escaping @Sendable (_ cleared: @escaping @Sendable () -> Void) async throws -> Void
  ) async {
    let turnedAway = Ending()
    let ticket = doorway.enter(from: address) { turnedAway.finish() }
    defer { doorway.leave(ticket) }
    try? await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask {
        try await lanes { doorway.letIn(ticket) }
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
