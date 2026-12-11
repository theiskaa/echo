import Synchronization

/// What a link carries, counted where Echo hands bytes to QUIC and takes them from it, on every lane and side stream.
/// It holds nothing of the connection, so a session keeps it after its link goes. A class, as its `Mutex` can't be
/// copied and every stream of the connection shares it.
///
/// A count costs about 5 ns (measured on an M-series Mac, release build), against at most a few hundred messages a
/// second.
public final class LinkTally: Sendable {
  private struct State {
    var count = StreamCount()
    var route = DataCount.Route.lan
  }

  private let state = Mutex(State())

  /// A link that has carried nothing yet, over the local network until its route is known.
  package init() {}

  /// What the link has carried so far each way, as IP packets and bytes: an estimate.
  public var carried: DataCount {
    let (count, route) = state.withLock { ($0.count, $0.route) }
    return DataCount(count, over: route)
  }

  /// The way the link's packets go, once its connection has a path.
  var route: DataCount.Route {
    get { state.withLock { $0.route } }
    set { state.withLock { $0.route = newValue } }
  }

  /// One message of `bytes` handed to QUIC.
  package func sent(_ bytes: Int) {
    state.withLock { $0.count.sent(bytes) }
  }

  /// One message of `bytes` taken from QUIC.
  package func received(_ bytes: Int) {
    state.withLock { $0.count.received(bytes) }
  }
}
