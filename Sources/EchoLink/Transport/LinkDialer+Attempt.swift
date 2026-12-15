import EchoWire
import Foundation
import Network
import Synchronization

extension LinkDialer {
  /// One try at a Mac: a connection, its handshake and its three lanes, within `limit`.
  ///
  /// - Parameters:
  ///   - endpoint: Where the Mac is.
  ///   - call: Who is dialled, as whom, and the key it must prove.
  ///   - limit: How long the try has.
  ///   - clock: The clock its time is counted on.
  ///   - kept: What keeps the link, and the side streams it opens, once the other Mac ended them.
  ///   - heard: Told why the try has no answer when it makes no link.
  /// - Returns: The link.
  /// - Throws: ``LinkError/otherKey(_:)``, ``LinkError/unreachable(_:)``, ``LinkError/tailscaleOff(_:)`` or
  ///   ``LinkError/closed``, as the dial says.
  static func attempt(
    _ endpoint: NWEndpoint,
    _ call: Call,
    within limit: Duration,
    clock: some Clock<Duration>,
    keptBy kept: KeptParts,
    _ heard: @escaping @Sendable (ProbeAnswer) -> Void
  ) async throws(LinkError) -> Link {
    let ending = Ending()
    // Told when the Mac presents a key other than the pinned one, so the dial ends at once and the person is told
    // that, not that it is away.
    let (refusals, refuse) = AsyncStream<LinkError>.makeStream()
    // What the connection last waited or failed on: what tells a probe's missing answer apart.
    let trouble = Mutex<NWError?>(nil)
    let connection = NetworkConnection<QUIC>(
      to: endpoint,
      using: LinkParameters.parameters(call.identity) { key in
        let accepted = accepts(key, expecting: call.expecting)
        if !accepted {
          refuse.yield(.otherKey(call.name))
        }
        return accepted
      }
    )
    .onStateUpdate { _, state in
      LinkParameters.report(state, to: ending)
      switch state {
      case .waiting(let error), .failed(let error):
        trouble.withLock { $0 = error }
      default:
        break
      }
    }
    // A lane that couldn't open says why, as the connection's own state may not.
    let note: @Sendable (NWError) -> Void = { error in trouble.withLock { $0 = error } }
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    let elapsed = clock.elapsed()
    // The path as the time runs out, kept before the deadline cancels the connection, whose path then shows no
    // interface whatever it had. To a tailnet address it read `other` with Tailscale on (macOS 27) and `wifi` with it
    // off (an iPad Air). A connection's first 10 ms show no interface either (macOS 27), so it is never read sooner.
    let late = Mutex<NWPath?>(nil)
    let runningOut: @Sendable (Duration) async throws -> Void = {
      try await pause($0)
      late.withLock { $0 = connection.currentPath }
    }
    defer {
      refuse.finish()
      log(connection, late: late.withLock { $0 }, after: elapsed())
    }
    do {
      return try await withDeadline(limit, failure: .unreachable(call.name), endingOn: refusals, pause: runningOut) {
        () async throws(LinkError) -> Link in
        try await link(on: connection, call, ending: ending, keptBy: kept, noting: note, pause: pause)
      }
    } catch {
      let path = late.withLock { $0 }
      if case .hostPort(let host, _) = endpoint {
        let answer = ProbeAnswer.unanswered(
          by: error,
          at: host,
          waitingOn: trouble.withLock { $0 },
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

  // Opens the three lanes on a connection and makes its link, which opens the file lane's streams on it too.
  private static func link(
    on connection: NetworkConnection<QUIC>,
    _ call: Call,
    ending: Ending,
    keptBy kept: KeptParts,
    noting note: @escaping @Sendable (NWError) -> Void,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Link {
    let tally = LinkTally()
    let control: LaneStream<ControlMessage> = try await open(on: connection, counting: tally, noting: note)
    let input: LaneStream<InputMessage> = try await open(on: connection, counting: tally, noting: note)
    let video: LaneStream<Frame> = try await open(on: connection, counting: tally, noting: note)
    guard let peer = LinkParameters.peer(of: connection) else {
      throw .unreachable(call.name)
    }
    let path = connection.currentPath
    tally.takes(DataCount.Route(path?.remoteEndpoint))
    // QUIC drops a connection after 30 s without packets, as it is while the person decides about pairing or the
    // screen is still. Pings keep it; a Mac that is really gone still ends it after 30 s.
    connection.keepalive = .on
    return Link(
      local: call.identity.keyHash,
      peer: peer,
      control: control,
      input: input,
      video: video,
      datagrams: Datagrams(connection: connection, counting: tally, pause: pause),
      ending: ending,
      opening: { () async throws(LinkError) -> SideStream<FileMessage> in
        try await withDeadline(LinkParameters.sideLimit, failure: .notOpened, pause: pause) {
          () async throws(LinkError) -> SideStream<FileMessage> in
          try await SideStream<FileMessage>.open(on: connection, counting: tally, keptBy: kept) { stream in
            stream.state == .ready && !ending.hasEnded && connection.state == .ready
          }
        }
      },
      kept: kept,
      quiet: { connection.keepalive = .off },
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
