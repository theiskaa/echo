import Synchronization

/// What a link carries, counted where Echo hands bytes to QUIC and takes them from it, on every lane and side stream.
/// It holds nothing of the connection, so a session keeps it after its link goes. A class, as its `Mutex` can't be
/// copied and every stream of the connection shares it, and not an actor, as a frame is counted without a wait.
///
/// A count costs about 5 ns (measured on an M-series Mac, release build), against at most a few hundred messages a
/// second.
public final class LinkTally: Sendable {
  private let count = Mutex(StreamCount())

  /// A link that has carried nothing yet, by a way it can't tell until its route is known.
  package init() {}

  /// What the link has carried so far each way, as IP packets and bytes: an estimate.
  public var carried: DataCount {
    DataCount(count.withLock { $0 })
  }

  /// What the link has carried so far, and the route the estimate takes, as the log shows them.
  public var logLine: String {
    let count = count.withLock { $0 }
    return "\(DataCount(count).logLine) over \(count.route.logLine)"
  }

  /// Whether the other end's address is in Tailscale's ranges, as its connection's path said; never the address. Nil
  /// until a path gave the address, or when none did.
  public var isOverTailnet: Bool? {
    count.withLock { $0.route.known ? $0.route.tailnet : nil }
  }

  /// The link's packets go by `route` from now on, as its connection's path says.
  func takes(_ route: DataCount.Route) {
    count.withLock { $0.route = route }
  }

  /// One message of `bytes` handed to QUIC.
  package func sent(_ bytes: Int) {
    count.withLock { $0.sent(bytes) }
  }

  /// One message of `bytes` taken from QUIC.
  package func received(_ bytes: Int) {
    count.withLock { $0.received(bytes) }
  }

  /// One datagram of `bytes` handed to QUIC.
  package func sentDatagram(_ bytes: Int) {
    count.withLock { $0.sentDatagram(bytes) }
  }

  /// One datagram of `bytes` taken from QUIC.
  package func receivedDatagram(_ bytes: Int) {
    count.withLock { $0.receivedDatagram(bytes) }
  }
}
