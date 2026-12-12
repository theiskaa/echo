import EchoWire
import Network

extension LinkListener {
  /// One connection the listener took: the streams its viewer opens, sorted into the session's three lanes and the
  /// file lane's side streams, and its link once the three lanes are open.
  struct Taken: Sendable {
    /// The session's lanes as they come.
    let arrivals = LaneArrivals<QUIC.Stream<QUICStream>>()
    private let connection: NetworkConnection<QUIC>
    private let local: KeyHash
    private let ending: Ending
    private let visit: DoorVisit
    private let health: @Sendable () async -> LinkHealth?
    private let sides: SideArrivals
    private let tally = LinkTally()

    /// A connection just taken.
    ///
    /// - Parameters:
    ///   - connection: The connection.
    ///   - local: This Mac's key.
    ///   - ending: Fires when the connection ends.
    ///   - visit: The connection at the door.
    ///   - health: Reads what QUIC believes of its path.
    init(
      _ connection: NetworkConnection<QUIC>,
      local: KeyHash,
      ending: Ending,
      visit: DoorVisit,
      health: @escaping @Sendable () async -> LinkHealth?
    ) {
      self.connection = connection
      self.local = local
      self.ending = ending
      self.visit = visit
      self.health = health
      sides = SideArrivals { Self.grantStreams($0, on: connection, unless: ending) }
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
      // Any stream shows the key, as one has now arrived, and the door decides on the first; none is read before.
      guard await visit.through(LinkParameters.peer(of: connection)) else {
        EndedConnections.keep(stream, weighing: EndedConnections.stream)
        await arrivals.untilFinished()
        return
      }
      // A stream whose lane byte never came, as a probe that hangs up at once leaves, is kept, as are those of a lane
      // this version doesn't know, which end that stream only, so a later viewer's extra lanes don't end the link.
      // Read as bytes: a stream that ends empty hands back none, which Network's typed receive traps on.
      guard let byte = try? await stream.receive(exactly: 1).content.first, let lane = try? Lane(byte: byte) else {
        EndedConnections.keep(stream, weighing: EndedConnections.stream)
        return
      }
      tally.received(1)
      guard !lane.isSide else {
        await side(stream)
        return
      }
      // Every lane a viewer opens is kept, never let go, as `EndedConnections` says: on this side Network cancels the
      // handlers itself when the viewer goes, so nothing here can tell who ended a connection, and a probe from a
      // viewer's panel that hangs up at once trapped on macOS 26.2 as its streams went. With no pings from this end,
      // a connection the viewer left times out by itself.
      EndedConnections.keep(stream, weighing: EndedConnections.stream)
      guard let streams = await arrivals.add(stream, as: lane) else {
        await arrivals.untilFinished()
        return
      }
      if let peer = LinkParameters.peer(of: connection) {
        tally.takes(DataCount.Route(connection.currentPath?.remoteEndpoint))
        await session(
          Link(
            local: local,
            peer: peer,
            control: LaneStream(stream: streams.control, counting: tally),
            input: LaneStream(stream: streams.input, counting: tally),
            video: LaneStream(stream: streams.video, counting: tally),
            ending: ending,
            arrivals: sides,
            cleared: visit.letIn,
            health: health,
            tally: tally
          )
        )
      }
      sides.close()
      await arrivals.finish()
      throw .closed
    }

    // A side stream goes to the session behind a hold that keeps it for good from the moment it arrives, as the lanes
    // are kept: on macOS 26.2 a stream let go once it is no longer connected traps, and the viewer may reset one at
    // any moment. The session ends it once its transfer is over, or it is ended at once when no session takes it; then
    // `sides` says whether the viewer is granted one stream more. The handler waits until then, so the stream lives no
    // shorter than it does.
    private func side(_ stream: QUIC.Stream<QUICStream>) async {
      await sides.arrived(stream) { hold in
        SideStream(holding: hold, counting: tally)
      }
    }

    // Lets the viewer open `more` streams. Network grants a new one only as an earlier one is let go, which this side
    // never does, so it raises the limit itself, in turn with every other grant on the connection (`SideArrivals`);
    // with the connection ended there is nothing to grant.
    private static func grantStreams(_ more: Int, on connection: NetworkConnection<QUIC>, unless ending: Ending) {
      guard !ending.hasEnded,
        let quic = connection.metadata(definition: NWProtocolQUIC.definition) as? NWProtocolQUIC.Metadata
      else {
        return
      }
      quic.localMaxStreamsBidirectional += more
    }
  }
}
