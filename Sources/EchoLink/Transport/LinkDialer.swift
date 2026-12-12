import EchoWire
import Foundation
import Network
import Synchronization

/// The viewer's side: reaches a Mac, proves who both are, and opens the three lanes.
public enum LinkDialer {
  /// Connects to the Mac at `address`.
  ///
  /// QUIC finishes this side of the handshake first, so the other Mac may still refuse this one after the link
  /// returns: only its welcome proves it let this Mac in.
  ///
  /// - Parameters:
  ///   - address: A host name or address.
  ///   - name: The Mac's name, for the sentence when it can't be reached.
  ///   - identity: This Mac's certificate.
  ///   - expecting: The key it was paired with, or nil to accept any key while pairing.
  ///   - limit: How long to try, ``limit`` unless said. From four seconds, a connection that hasn't opened by half of
  ///     it is tried once more, afresh.
  /// - Returns: The link.
  /// - Throws: ``LinkError/otherKey(_:)`` when it answers with another key than `expecting`;
  ///   ``LinkError/unreachable(_:)`` when it doesn't answer in time, or ``LinkError/tailscaleOff(_:)`` when that was at
  ///   a tailnet address with Tailscale off here; ``LinkError/closed`` when the connection ends before its lanes are
  ///   open.
  public static func dial(
    _ address: String,
    name: String,
    identity: Identity,
    expecting: KeyHash?,
    within limit: Duration = LinkDialer.limit
  ) async throws(LinkError) -> Link {
    try await dial(
      .hostPort(host: NWEndpoint.Host(address), port: NWEndpoint.Port(integerLiteral: LinkParameters.port)),
      name: name,
      identity: identity,
      expecting: expecting,
      within: limit
    )
  }

  #if DEBUG
    /// Connects through a relay on this Mac at `address` and `port`, as ``dial(_:name:identity:expecting:within:)``
    /// connects to a Mac, the key still proven by the Mac's own handshake: a debug build's way to make a real stall.
    public static func dial(
      _ address: String,
      port: UInt16,
      name: String,
      identity: Identity,
      expecting: KeyHash?,
      within limit: Duration
    ) async throws(LinkError) -> Link {
      try await dial(
        .hostPort(host: NWEndpoint.Host(address), port: NWEndpoint.Port(integerLiteral: port)),
        name: name,
        identity: identity,
        expecting: expecting,
        within: limit
      )
    }
  #endif

  // `heard` is told why each try that made no link has no answer, for a look's report.
  private static func dial(
    _ endpoint: NWEndpoint,
    name: String,
    identity: Identity,
    expecting: KeyHash?,
    within limit: Duration,
    heard: @escaping @Sendable (ProbeAnswer) -> Void = { _ in }
  ) async throws(LinkError) -> Link {
    guard limit >= retriedFrom else {
      return try await attempt(endpoint, name: name, identity: identity, expecting: expecting, within: limit, heard)
    }
    let first = limit / 2
    do {
      return try await attempt(endpoint, name: name, identity: identity, expecting: expecting, within: first, heard)
    } catch .unreachable, .tailscaleOff {
      return try await attempt(
        endpoint,
        name: name,
        identity: identity,
        expecting: expecting,
        within: limit - first,
        heard
      )
    }
  }

  /// How long a dial tries unless told: enough for a handshake across the world and back on a slow link, short enough
  /// that a Mac that isn't there is reported while the person still waits.
  public static let limit = Duration.seconds(5)

  // A dial this long tries twice, the second time on a fresh connection from a new port. Seen on macOS 26.2 over
  // Tailscale: a handshake whose first packets came 600 ms late, as the shared Mac's Wi-Fi woke, was split by the
  // shared Mac across seven half-open connections from the one port, so none finished and the dial ran out at 5 s; a
  // new dial a few seconds later finished in 50 ms. A working handshake takes a round trip or two, well within half.
  // Tailscale found off is tried again too, as it may still be coming up; in a race the address asked for takes its
  // whole limit to give up anyway, so the second try costs nothing there.
  private static let retriedFrom = Duration.seconds(4)

  private static func attempt(
    _ endpoint: NWEndpoint,
    name: String,
    identity: Identity,
    expecting: KeyHash?,
    within limit: Duration,
    _ heard: @escaping @Sendable (ProbeAnswer) -> Void
  ) async throws(LinkError) -> Link {
    let ending = Ending()
    let tally = LinkTally()
    // Told when the Mac presents a key other than the pinned one, so the dial ends at once and the person is told
    // that, not that it is away.
    let (refusals, refuse) = AsyncStream<LinkError>.makeStream()
    // What the connection last waited or failed on: what tells a probe's missing answer apart.
    let trouble = Mutex<NWError?>(nil)
    let connection = NetworkConnection<QUIC>(
      to: endpoint,
      using: LinkParameters.parameters(identity) { key in
        let accepted = accepts(key, expecting: expecting)
        if !accepted {
          refuse.yield(.otherKey(name))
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
    // A real dial waits on the real clock: it is reached over the network, never in a unit test.
    let pause: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    let started = ContinuousClock.now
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
      log(connection, late: late.withLock { $0 }, after: .now - started)
    }
    do {
      return try await withDeadline(limit, failure: .unreachable(name), endingOn: refusals, pause: runningOut) {
        () async throws(LinkError) -> Link in
        let control: LaneStream<ControlMessage> = try await open(on: connection, counting: tally, noting: note)
        let input: LaneStream<InputMessage> = try await open(on: connection, counting: tally, noting: note)
        let video: LaneStream<Frame> = try await open(on: connection, counting: tally, noting: note)
        guard let peer = LinkParameters.peer(of: connection) else {
          throw .unreachable(name)
        }
        let path = connection.currentPath
        tally.takes(DataCount.Route(path?.remoteEndpoint))
        // QUIC drops a connection after 30 s without packets, as it is while the person decides about pairing or the
        // screen is still. Pings keep it; a Mac that is really gone still ends it after 30 s.
        connection.keepalive = .on
        return Link(
          local: identity.keyHash,
          peer: peer,
          control: control,
          input: input,
          video: video,
          ending: ending,
          opening: { () async throws(LinkError) -> SideStream<FileMessage> in
            try await withDeadline(LinkParameters.sideLimit, failure: .notOpened, pause: pause) {
              () async throws(LinkError) -> SideStream<FileMessage> in
              try await SideStream<FileMessage>.open(on: connection, counting: tally) { stream in
                stream.state == .ready && !ending.hasEnded && connection.state == .ready
              }
            }
          },
          quiet: { connection.keepalive = .off },
          health: { await LinkHealth.read(connection) },
          tally: tally,
          interface: path?.availableInterfaces.first.map { LinkInterface($0.type) }
        )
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
      throw .tailscaleOff(name)
    }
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

  /// Whether the Mac at `address` is sharing now, and by which key: a handshake and its lanes, then nothing, so the
  /// Mac never starts a session. Any key is taken unless one is expected: the probe decides nothing, and the key it
  /// brings back tells one Mac apart under two addresses, two Macs of one name, and a paired Mac whose key changed. A
  /// Mac is opened only by a dial that expects the key it was paired with.
  ///
  /// - Parameters:
  ///   - address: A host name or address.
  ///   - identity: This Mac's certificate.
  ///   - expecting: The only key taken, as at a paired Mac's route; any when nil.
  /// - Returns: Its key's hash when it answered within two seconds, or why it didn't.
  public static func ask(_ address: String, identity: Identity, expecting: KeyHash?) async -> ProbeAnswer {
    let unanswered = Mutex(ProbeAnswer.noAnswer)
    do {
      let link = try await dial(
        .hostPort(host: NWEndpoint.Host(address), port: NWEndpoint.Port(integerLiteral: LinkParameters.port)),
        name: address,
        identity: identity,
        expecting: expecting,
        within: .seconds(2)
      ) { answer in
        unanswered.withLock { $0 = answer }
      }
      return .sharing(link.peer)
    } catch {
      return unanswered.withLock { $0 }
    }
  }

  /// Whether a dial takes the key the Mac presented: only the one it was paired with, or any while pairing or probing.
  ///
  /// - Parameters:
  ///   - key: The key the Mac presented.
  ///   - expecting: The key it was paired with, or nil.
  /// - Returns: Whether the handshake goes on.
  static func accepts(_ key: KeyHash, expecting: KeyHash?) -> Bool {
    expecting.map { $0 == key } ?? true
  }

  /// Whether a dial that nobody answered found Tailscale off here. An address in Tailscale's own ranges is reached only
  /// through its tunnel, which Network shows as an interface of type `other`, so a path there with none says it is off.
  /// A name is never judged, as its path is read before it resolves, nor is any other address. 100.64.0.0/10 is also
  /// carriers' own space, so a Mac that doesn't answer at a carrier's address there reads as Tailscale off too.
  ///
  /// - Parameters:
  ///   - host: Where the dial went.
  ///   - interfaces: The types of the interfaces its path showed as its time ran out.
  /// - Returns: Whether Tailscale is off on this device.
  static func findsTailscaleOff(at host: NWEndpoint.Host, over interfaces: [NWInterface.InterfaceType]) -> Bool {
    let onTailnet =
      switch host {
      case .ipv4(let address): TailnetRoute(.ipv4, bytes: Array(address.rawValue)) != nil
      case .ipv6(let address): TailnetRoute(.ipv6, bytes: Array(address.rawValue)) != nil
      default: false
      }
    return onTailnet && !interfaces.contains(.other)
  }

  // Opens one lane, telling `note` the network's reason when it can't.
  private static func open<Message: LaneMessage>(
    on connection: NetworkConnection<QUIC>,
    counting tally: LinkTally,
    noting note: @Sendable (NWError) -> Void
  ) async throws(LinkError) -> LaneStream<Message> {
    let stream: QUIC.Stream<QUICStream>
    do {
      stream = try await connection.openStream()
    } catch {
      if let error = error as? NWError {
        note(error)
      }
      throw .closed
    }
    try await ShieldedSend.send(Data([Message.lane.rawValue]), on: stream, counting: tally)
    return LaneStream(stream: stream, counting: tally)
  }
}
