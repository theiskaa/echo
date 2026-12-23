import EchoWire
import Foundation
import Network
import Synchronization

/// The viewer's side: reaches a Mac, proves who both are, and opens the three lanes.
public enum LinkDialer {
  // Who a dial is for: the Mac's name, for the sentence when it can't be reached, this Mac's certificate, and the key
  // the Mac was paired with, or nil to accept any key while pairing or probing.
  struct Call: Sendable {
    let name: String
    let identity: Identity
    let expecting: KeyHash?
  }

  /// Connects to the Mac at `address`.
  ///
  /// QUIC finishes this side of the handshake first, so the other Mac may still refuse this one after the link
  /// returns: only its welcome proves it let this Mac in. The dial's time is counted on the system's clock.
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
    let call = Call(name: name, identity: identity, expecting: expecting)
    return try await dial(
      address,
      port: LinkParameters.port,
      call,
      within: limit,
      clock: ContinuousClock(),
      keptBy: EndedConnections.kept
    )
  }

  /// Connects to the Mac at `address` as ``dial(_:name:identity:expecting:within:)`` does, its time counted on `clock`.
  ///
  /// - Parameters:
  ///   - address: A host name or address.
  ///   - name: The Mac's name, for the sentence when it can't be reached.
  ///   - identity: This Mac's certificate.
  ///   - expecting: The key it was paired with, or nil to accept any key while pairing.
  ///   - limit: How long to try.
  ///   - clock: The clock the dial's time is counted on.
  /// - Returns: The link.
  /// - Throws: What ``dial(_:name:identity:expecting:within:)`` throws.
  public static func dial(
    _ address: String,
    name: String,
    identity: Identity,
    expecting: KeyHash?,
    within limit: Duration,
    clock: some Clock<Duration>
  ) async throws(LinkError) -> Link {
    let call = Call(name: name, identity: identity, expecting: expecting)
    return try await dial(
      address,
      port: LinkParameters.port,
      call,
      within: limit,
      clock: clock,
      keptBy: EndedConnections.kept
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
      let call = Call(name: name, identity: identity, expecting: expecting)
      return try await dial(
        address,
        port: port,
        call,
        within: limit,
        clock: ContinuousClock(),
        keptBy: EndedConnections.kept
      )
    }
  #endif

  // Where a dial goes: Echo's port, or in a debug build and a test another on this Mac, the streams it opens kept by
  // `kept`.
  static func dial(
    _ address: String,
    port: UInt16,
    _ call: Call,
    within limit: Duration,
    clock: some Clock<Duration>,
    keptBy kept: KeptParts
  ) async throws(LinkError) -> Link {
    let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(address), port: NWEndpoint.Port(integerLiteral: port))
    return try await trying(within: limit) { (limit: Duration) async throws(LinkError) -> Link in
      try await attempt(endpoint, call, within: limit, clock: clock, keptBy: kept) {
        (dialled: DialledConnection) async throws(LinkError) -> Link in
        try await link(on: dialled, call, keptBy: kept) { try await clock.sleep(for: $0) }
      }
    }
  }

  /// Tries within `limit`; from ``retriedFrom``, a try nobody answered by half of it is made once more, afresh, in
  /// what is left.
  ///
  /// - Parameters:
  ///   - limit: How long to try.
  ///   - attempt: One try, within the time given.
  /// - Returns: What the try that connected made.
  /// - Throws: The last try's error.
  static func trying<Value>(
    within limit: Duration,
    _ attempt: (Duration) async throws(LinkError) -> Value
  ) async throws(LinkError) -> Value {
    guard limit >= retriedFrom else {
      return try await attempt(limit)
    }
    let first = limit / 2
    do {
      return try await attempt(first)
    } catch .unreachable, .tailscaleOff {
      return try await attempt(limit - first)
    }
  }

  /// How long a dial tries unless told: enough for a handshake across the world and back on a slow link, short enough
  /// that a Mac that isn't there is reported while the person still waits.
  public static let limit = Duration.seconds(5)

  // How long a probe is given: the panel shows a Mac that answers no sooner as not sharing.
  private static let probeLimit = Duration.seconds(2)

  // A dial this long tries twice, the second time on a fresh connection from a new port. Seen on macOS 26.2 over
  // Tailscale: a handshake whose first packets came 600 ms late, as the shared Mac's Wi-Fi woke, was split by the
  // shared Mac across seven half-open connections from the one port, so none finished and the dial ran out at 5 s; a
  // new dial a few seconds later finished in 50 ms. A working handshake takes a round trip or two, well within half.
  // Tailscale found off is tried again too, as it may still be coming up; in a race the address asked for takes its
  // whole limit to give up anyway, so the second try costs nothing there.
  static let retriedFrom = Duration.seconds(4)

  /// Whether the Mac at `address` is sharing now, and by which key: a handshake alone, so the Mac never starts a
  /// session, and neither Mac has a stream to keep below macOS 27 (`EndedConnections`), however often one looks. Any
  /// key is taken unless one is expected: the probe decides nothing, and the key it brings back tells one Mac apart
  /// under two addresses, two Macs of one name, and a paired Mac whose key changed. A Mac is opened only by a dial that
  /// expects the key it was paired with. Its time is counted on the system's clock.
  ///
  /// - Parameters:
  ///   - address: A host name or address.
  ///   - identity: This Mac's certificate.
  ///   - expecting: The only key taken, as at a paired Mac's route; any when nil.
  /// - Returns: Its key's hash when it answered within two seconds, or why it didn't.
  public static func ask(_ address: String, identity: Identity, expecting: KeyHash?) async -> ProbeAnswer {
    await ask(address, identity: identity, expecting: expecting, clock: ContinuousClock())
  }

  /// Whether the Mac at `address` is sharing now, as ``ask(_:identity:expecting:)`` asks, its two seconds counted on
  /// `clock`.
  ///
  /// - Parameters:
  ///   - address: A host name or address.
  ///   - identity: This Mac's certificate.
  ///   - expecting: The only key taken; any when nil.
  ///   - clock: The clock the probe's time is counted on.
  /// - Returns: Its key's hash when it answered in time, or why it didn't.
  public static func ask(
    _ address: String,
    identity: Identity,
    expecting: KeyHash?,
    clock: some Clock<Duration>
  ) async -> ProbeAnswer {
    let call = Call(name: address, identity: identity, expecting: expecting)
    return await ask(address, port: LinkParameters.port, call, clock: clock, keptBy: EndedConnections.kept)
  }

  // Where a probe goes: Echo's port, or in a test another on this Mac.
  static func ask(
    _ address: String,
    port: UInt16,
    _ call: Call,
    clock: some Clock<Duration>,
    keptBy kept: KeptParts
  ) async -> ProbeAnswer {
    let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(address), port: NWEndpoint.Port(integerLiteral: port))
    let unanswered = Mutex(ProbeAnswer.noAnswer)
    do throws(LinkError) {
      let key = try await attempt(endpoint, call, within: probeLimit, clock: clock, keptBy: kept) { answer in
        unanswered.withLock { $0 = answer }
      } reaching: { (dialled: DialledConnection) async throws(LinkError) -> KeyHash in
        try await dialled.shake()
      }
      return .sharing(key)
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

  // Opens one lane, its stream kept by `kept` from the moment it opens, noting the network's reason when it can't.
  static func open<Message: LaneMessage>(
    on dialled: DialledConnection,
    keptBy kept: KeptParts,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>,
    counting tally: LinkTally
  ) async throws(LinkError) -> LaneStream<Message> {
    let stream: QUIC.Stream<QUICStream>
    do {
      stream = try await dialled.connection.openStream()
    } catch {
      if let error = error as? NWError {
        dialled.note(error)
      }
      throw .closed
    }
    kept.keep(stream)
    try await ShieldedSend.send(Data([Message.lane.rawValue]), on: stream, counting: tally)
    return LaneStream(stream: stream, counting: tally, receiving: receiving)
  }
}
