import EchoWire
import Foundation
import Network
import Synchronization

extension LinkDialer {
  /// One try at a Mac: a connection, and what `reaching` makes of it, within `limit`.
  ///
  /// - Parameters:
  ///   - endpoint: Where the Mac is.
  ///   - call: Who is dialled, as whom, and the key it must prove.
  ///   - limit: How long the try has.
  ///   - clock: The clock its time is counted on.
  ///   - kept: What keeps every stream opened on the connection.
  ///   - heard: Told why the try has no answer when it fails.
  ///   - reaching: Starts the connection and goes as far as is asked: a look's handshake, or a dial's lanes.
  /// - Returns: What `reaching` made.
  /// - Throws: ``LinkError/otherKey(_:)``, ``LinkError/unreachable(_:)``, ``LinkError/tailscaleOff(_:)`` or
  ///   ``LinkError/closed``, as the dial says.
  static func attempt<Reached: Sendable>(
    _ endpoint: NWEndpoint,
    _ call: Call,
    within limit: Duration,
    clock: some Clock<Duration>,
    keptBy kept: KeptParts,
    heard: @escaping @Sendable (ProbeAnswer) -> Void = { _ in },
    reaching: @escaping @Sendable (DialledConnection) async throws(LinkError) -> Reached
  ) async throws(LinkError) -> Reached {
    // Told when the Mac presents a key other than the pinned one, so the dial ends at once and the person is told
    // that, not that it is away.
    let (refusals, refuse) = AsyncStream<LinkError>.makeStream()
    let parameters = LinkParameters.parameters(call.identity) { key in
      let accepted = accepts(key, expecting: call.expecting)
      if !accepted {
        refuse.yield(.otherKey(call.name))
      }
      return accepted
    }
    let dialling = await DialledConnection.to(endpoint, using: parameters, keptBy: kept) {
      try await clock.sleep(for: $0)
    }
    guard let dialled = dialling else {
      throw .closed
    }
    let connection = dialled.connection
    let elapsed = clock.elapsed()
    // The path as the time runs out, kept before the deadline cancels the connection, whose path then shows no
    // interface whatever it had. To a tailnet address it read `other` with Tailscale on (macOS 27) and `wifi` with it
    // off (an iPad Air). A connection's first 10 ms show no interface either (macOS 27), so it is never read sooner.
    let late = Mutex<NWPath?>(nil)
    let runningOut: @Sendable (Duration) async throws -> Void = {
      try await clock.sleep(for: $0)
      late.withLock { $0 = connection.currentPath }
    }
    defer {
      refuse.finish()
      log(connection, late: late.withLock { $0 }, after: elapsed())
    }
    do {
      return try await withDeadline(limit, failure: .unreachable(call.name), endingOn: refusals, pause: runningOut) {
        () async throws(LinkError) -> Reached in
        try await reaching(dialled)
      }
    } catch {
      let path = late.withLock { $0 }
      if case .hostPort(let host, _) = endpoint {
        let answer = ProbeAnswer.unanswered(
          by: error,
          at: host,
          waitingOn: dialled.lastTrouble,
          reason: path?.unsatisfiedReason,
          over: path?.availableInterfaces.map(\.type)
        )
        heard(answer)
      }
      guard case .unreachable = error, case .hostPort(let host, _) = endpoint, let path,
        findsTailscaleOff(at: host, over: path.availableInterfaces.map(\.type))
      else {
        throw error
      }
      throw .tailscaleOff(call.name)
    }
  }

  /// Opens the three lanes on a connection and makes its link, which opens the file lane's streams on it too.
  ///
  /// - Parameters:
  ///   - dialled: The connection.
  ///   - call: Who is dialled, and as whom.
  ///   - pause: The clock's sleep.
  /// - Returns: The link.
  /// - Throws: ``LinkError/closed`` when the connection ended first, ``LinkError/unreachable(_:)`` when it shows no
  ///   key, ``LinkError/otherKey(_:)`` when it shows one the dial doesn't take.
  static func link(
    on dialled: DialledConnection,
    _ call: Call,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Link {
    let connection = dialled.connection
    let tally = LinkTally()
    let receiving = ShieldedReceive(keptBy: dialled.kept)
    func lane<Message: LaneMessage>() async throws(LinkError) -> LaneStream<Message> {
      try await open(on: dialled, receiving: receiving, counting: tally)
    }
    let control: LaneStream<ControlMessage> = try await lane()
    let input: LaneStream<InputMessage> = try await lane()
    let video: LaneStream<Frame> = try await lane()
    guard let shown = LinkParameters.peer(of: connection) else {
      throw .unreachable(call.name)
    }
    let peer = try checked(shown, for: call)
    let path = connection.currentPath
    tally.takes(DataCount.Route(path?.remoteEndpoint))
    // QUIC drops a connection after 30 s without packets, as it is while the person decides about pairing or the
    // screen is still. Pings keep it; a Mac that is really gone still ends it after 30 s.
    LinkParameters.quic(of: connection)?.keepAlive = .on
    return Link(
      local: call.identity.keyHash,
      peer: peer,
      control: control,
      input: input,
      video: video,
      datagrams: Datagrams(connection: connection, through: dialled.openings, counting: tally, pause: pause),
      ending: dialled.ending,
      opening: sides(
        keptBy: dialled.kept,
        pause: pause,
        open: { [openings = dialled.openings] in try await openings.open { try await connection.openStream() } },
        start: { hold throws(LinkError) in
          try await SideStream.started(on: hold, counting: tally, receiving: receiving)
        }
      ),
      ends: { dialled.end() },
      health: { await LinkHealth.read(connection, pause: pause) },
      tally: tally,
      interface: path?.availableInterfaces.first.map { LinkInterface($0.type) }
    )
  }

  // How a dial ended, how long it took, and the way its path went, as Network saw it when the time ran out or, once
  // connected, now: what tells a handshake's time on each network, and whether a path to a tailnet address shows
  // Tailscale's tunnel. A dial that ended any other way was cancelled or failed, so its path is unknown. Never the
  // address.
  private static func log(_ connection: NetworkConnection<QUIC>, late: NWPath?, after time: Duration) {
    let state = String(describing: connection.state)
    let path = late ?? (connection.state == .ready ? connection.currentPath : nil)
    let status = path.map { String(describing: $0.status) } ?? "unknown"
    let interfaces = path.map { String(describing: $0.availableInterfaces.map(\.type)) } ?? "unknown"
    let reason = path.map { String(describing: $0.unsatisfiedReason) } ?? "unknown"
    Log.link.info(
      """
      A dial ended \(state, privacy: .public) after \(Int(time / .milliseconds(1)), privacy: .public) ms; its path \
      \(status, privacy: .public) over \(interfaces, privacy: .public), unsatisfied: \(reason, privacy: .public)
      """
    )
  }
}
