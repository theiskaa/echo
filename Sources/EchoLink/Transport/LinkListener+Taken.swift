import EchoWire
import Network

extension LinkListener {
  /// One connection the listener took: the streams its viewer opens, sorted into the session's three lanes and the
  /// file lane's side streams, and its link, with the connection's datagrams, once the three lanes are open.
  struct Taken: Sendable {
    /// The session's lanes as they come.
    let arrivals = LaneArrivals<QUIC.Stream<QUICStream>>()
    /// Fires once the connection's session is over, or it can have none, or it opened more streams than it may.
    let over = Ending()
    /// What this Mac is opening on the connection now: its datagrams' channel alone.
    let openings: Openings
    private let connection: NetworkConnection<QUIC>
    private let local: KeyHash
    private let ending: Ending
    private let visit: DoorVisit
    private let kept: KeptParts
    private let pause: @Sendable (Duration) async throws -> Void
    private let now: @Sendable () -> Duration
    private let health: @Sendable () async -> LinkHealth?
    private let sides: SideArrivals
    // How its streams are read: shielded where they are kept for good, as a cancelled read cancels its stream, which
    // stops the process on macOS 26.2 once Network is ending the connection; a stream whose reader gave up is read to
    // its end there (`ShieldedReceive`).
    private let receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
    private let tally = LinkTally()

    /// A connection just taken.
    ///
    /// - Parameters:
    ///   - connection: The connection.
    ///   - local: This Mac's key.
    ///   - ending: Fires when the connection ends.
    ///   - visit: The connection at the door.
    ///   - kept: What keeps its streams.
    ///   - pause: The clock's sleep.
    ///   - now: The time on that clock.
    ///   - health: Reads what QUIC believes of its path.
    init(
      _ connection: NetworkConnection<QUIC>,
      local: KeyHash,
      ending: Ending,
      visit: DoorVisit,
      kept: KeptParts,
      pause: @escaping @Sendable (Duration) async throws -> Void,
      now: @escaping @Sendable () -> Duration,
      health: @escaping @Sendable () async -> LinkHealth?
    ) {
      openings = Openings(pause: pause)
      self.connection = connection
      self.local = local
      self.ending = ending
      self.visit = visit
      self.kept = kept
      self.pause = pause
      self.now = now
      self.health = health
      receiving = ShieldedReceive(keptBy: kept)
      sides = SideArrivals(keptBy: kept) { Self.grantStreams($0, on: connection, unless: ending) }
    }

    /// Takes the connection's streams for as long as Network hands them over, running `session` once its three lanes
    /// are open.
    ///
    /// - Parameter session: The work for the connected Mac.
    /// - Throws: ``LinkError/closed``, however it ends.
    func lanes(_ session: @escaping @Sendable (Link) async -> Void) async throws(LinkError) {
      do {
        try await connection.inboundStreams { stream in
          try await take(stream, session)
        }
      } catch {
        throw .closed
      }
    }

    private func take(
      _ stream: QUIC.Stream<QUICStream>,
      _ session: @escaping @Sendable (Link) async -> Void
    ) async throws(LinkError) {
      let arrived = now()
      // A connection no session took that opens more than it may is ended.
      guard sides.taken || visit.arrived() else {
        over.finish()
        await keepUnread(stream, since: arrived)
        return
      }
      // Once this Mac keeps too much no stream more is taken: the session running then goes on with what it has.
      guard !kept.filled.hasEnded else {
        await keepUnread(stream, since: arrived)
        return
      }
      // Any stream shows the key, as one has now arrived, and the door decides on the first; none is read before. A
      // connection already gone shows none, and counts at the door as one that isn't paired.
      guard await visit.through(LinkParameters.peer(of: connection)) else {
        await keepUnread(stream, since: arrived)
        await arrivals.untilFinished()
        return
      }
      // A stream whose lane byte never came within the stream's second, as a viewer that hangs up at once leaves, is
      // kept, as are those of a lane this version doesn't know, which end that stream only, so a later viewer's extra
      // lanes don't end the link. Read as bytes: a stream that ends empty hands back none, which Network's typed
      // receive traps on.
      let byte = await Self.within(Self.unreadLimit - (now() - arrived), pause: pause) { [receiving] in
        try await receiving.receive(on: stream) { stream in
          try await stream.receive(exactly: 1)
            .content
            .first
        }
      }
      guard let byte = byte ?? nil, let lane = try? Lane(byte: byte) else {
        await keepUnread(stream, since: arrived)
        return
      }
      tally.received(1)
      // Filled while the byte came: the stream is kept as one no session reads.
      guard !kept.filled.hasEnded else {
        await keepUnread(stream, since: arrived)
        return
      }
      guard !lane.isSide else {
        await side(stream, since: arrived)
        return
      }
      // Below macOS 27 every lane a viewer opens is kept, never let go, as `EndedConnections` says: on this side
      // Network cancels the handlers itself when the viewer goes, so nothing here can tell who ended a connection, and
      // a probe from a viewer's panel that hangs up at once trapped on macOS 26.2 as its streams went. With no pings
      // from this end, a connection the viewer left times out by itself. A lane that comes twice is read and kept as
      // any stream no session reads is.
      let streams: (control: QUIC.Stream<QUICStream>, input: QUIC.Stream<QUICStream>, video: QUIC.Stream<QUICStream>)
      switch await arrivals.add(stream, as: lane) {
      case .refused:
        await keepUnread(stream, since: arrived)
        return
      case .waiting:
        kept.keep(stream, weighing: EndedConnections.lane)
        await arrivals.untilFinished()
        // Its session never formed: what the viewer sent on it is read and dropped, as on any stream no session reads.
        if await !arrivals.completed {
          await drain(stream)
        }
        return
      case .complete(let control, let input, let video):
        kept.keep(stream, weighing: EndedConnections.lane)
        streams = (control, input, video)
      }
      if let peer = LinkParameters.peer(of: connection) {
        tally.takes(DataCount.Route(connection.currentPath?.remoteEndpoint))
        let link = Link(
          local: local,
          peer: peer,
          control: LaneStream(stream: streams.control, counting: tally, receiving: receiving),
          input: LaneStream(stream: streams.input, counting: tally, receiving: receiving),
          video: LaneStream(stream: streams.video, counting: tally, receiving: receiving),
          datagrams: Datagrams(connection: connection, through: openings, counting: tally, pause: pause),
          ending: ending,
          arrivals: sides,
          cleared: visit.letIn,
          health: health,
          tally: tally
        )
        // Cancelled as the listener stops or the viewer goes: the connection is over then, so nothing opens on it.
        await withTaskCancellationHandler {
          await session(link)
        } onCancel: {
          openings.close()
        }
      }
      openings.close()
      sides.close()
      // What the viewer sent on the lanes after the session stopped reading them, as when it wasn't let in, is read and
      // dropped before they are kept on.
      async let control: Void = drain(streams.control)
      async let input: Void = drain(streams.input)
      async let video: Void = drain(streams.video)
      _ = await (control, input, video)
      // Ended now, the connection would cut short what is still opening on it.
      await openings.over.wait()
      await arrivals.finish()
      over.finish()
      throw .closed
    }

    // A stream no session reads is weighed as it is kept, then read to its end where it is kept, what it carried
    // dropped, so what it holds is the stream and not what the other Mac sent on it, which no one would ever read
    // (`EndedConnections`). The handler waits for what is left of its time since it arrived; one still sending then is
    // read on to its end by the read it left (`ShieldedReceive`). Weighed first, so streams still being read count
    // toward the most kept.
    private func keepUnread(_ stream: QUIC.Stream<QUICStream>, since arrived: Duration) async {
      kept.keep(stream, weighing: EndedConnections.unread)
      if kept.forGood {
        await readToEnd(stream, since: arrived)
      }
    }

    // A stream kept from before, which no one reads from now on, is read to its end, waited on for a second from now.
    private func drain(_ stream: QUIC.Stream<QUICStream>) async {
      if kept.forGood {
        await readToEnd(stream, since: now())
      }
    }

    private func readToEnd(_ stream: QUIC.Stream<QUICStream>, since arrived: Duration) async {
      let left = Self.unreadLimit - (now() - arrived)
      guard left > .zero else {
        return
      }
      await Self.readToEnd(within: left, pause: pause) { [receiving] in
        try await receiving.receive(on: stream) { try await ShieldedReceive.dropChunk(from: $0) }
      }
    }

    // A side stream goes to the session behind a hold that, below macOS 27, keeps it for good from the moment it
    // arrives, as the lanes are kept: on macOS 26.2 a stream let go once it is no longer connected traps, and the
    // viewer may reset one at any moment. The session ends it once its transfer is over, or, read to its end first,
    // it is ended at once when no session takes it; then `sides` says whether the viewer is granted one stream more.
    // The handler waits until then, so the stream lives no shorter than it does.
    private func side(_ stream: QUIC.Stream<QUICStream>, since arrived: Duration) async {
      let reading = SideReading<QUIC.Stream<QUICStream>>(
        unread: { await readToEnd($0, since: arrived) },
        leftover: { await drain($0) }
      )
      await sides.arrived(stream, reading: reading) { hold in
        SideStream(holding: hold, counting: tally, receiving: receiving)
      }
    }

    // Lets the viewer open `more` streams. Network grants a new one only as an earlier one is let go, which this side
    // never does where it keeps them, so there it raises the limit itself, in turn with every other grant on the
    // connection (`SideArrivals`); with the connection ended there is nothing to grant.
    private static func grantStreams(_ more: Int, on connection: NetworkConnection<QUIC>, unless ending: Ending) {
      guard !ending.hasEnded, let quic = LinkParameters.quic(of: connection) else {
        return
      }
      quic.localMaxStreamsBidirectional += more
    }

    /// How long the handler of a stream no session reads waits for it to end before it goes on: a second. One that
    /// ends, as an unknown lane's does, ends a round trip after its last byte, which on a network Echo crosses takes
    /// well under that; one still sending after it is read on to its end by the read the handler left.
    static let unreadLimit = Duration.seconds(1)

    /// What `work` gives back, or nil once `limit` is up or it fails.
    ///
    /// - Parameters:
    ///   - limit: How long to wait; none at all when it is up already.
    ///   - pause: The clock's sleep.
    ///   - work: The work.
    /// - Returns: Its answer, or nil.
    static func within<T: Sendable>(
      _ limit: Duration,
      pause: @escaping @Sendable (Duration) async throws -> Void,
      _ work: @escaping @Sendable () async throws -> T
    ) async -> T? {
      guard limit > .zero else {
        return nil
      }
      return await withTaskGroup(of: T?.self) { group in
        group.addTask {
          try? await work()
        }
        group.addTask {
          try? await pause(limit)
          return nil
        }
        let first = await group.next() ?? nil
        group.cancelAll()
        return first
      }
    }

    /// Reads with `receive` until it says the stream ended, fails, or `limit` is up.
    ///
    /// - Parameters:
    ///   - limit: How long to read for.
    ///   - pause: The clock's sleep.
    ///   - receive: Reads once, dropping what it read, and says whether the stream ended.
    static func readToEnd(
      within limit: Duration,
      pause: @escaping @Sendable (Duration) async throws -> Void,
      _ receive: @escaping @Sendable () async throws -> Bool
    ) async {
      await withTaskGroup(of: Void.self) { group in
        group.addTask {
          while !Task.isCancelled, (try? await receive()) == false {}
        }
        group.addTask {
          try? await pause(limit)
        }
        await group.next()
        group.cancelAll()
      }
    }
  }
}
