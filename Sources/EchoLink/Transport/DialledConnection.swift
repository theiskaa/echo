import EchoWire
import Network
import Synchronization

/// A connection this Mac dials: what Network says of it, and its end, which comes as it is told to, or as the last of
/// what holds this goes.
///
/// Where nothing is kept a connection ends as its own last copy goes, and this adds nothing. Where what a dial opens is
/// kept for good (`EndedConnections`), its streams hold the connection, so it never goes: there it is made inside
/// Network's own scope, the only public way to end a connection still held, which cancels it as it returns. A class, as
/// its going ends the connection too.
final class DialledConnection: Sendable {
  // What the connection last waited or failed on. A class, as Network's handler outlives what dialled.
  private final class Trouble: Sendable {
    let last = Mutex<NWError?>(nil)
  }

  /// The connection, not started yet as this is made.
  let connection: NetworkConnection<QUIC>
  /// Fires when it ends.
  let ending = Ending()
  private let shaken = Ending()
  private let trouble = Trouble()
  private let over: Ending

  private init(_ connection: NetworkConnection<QUIC>, over: Ending) {
    self.connection = connection
    self.over = over
    connection.onStateUpdate { [ending, shaken, trouble] _, state in
      LinkParameters.report(state, to: ending)
      switch state {
      case .ready, .cancelled:
        shaken.finish()
      case .failed(let error):
        trouble.last.withLock { $0 = error }
        shaken.finish()
      case .waiting(let error):
        trouble.last.withLock { $0 = error }
      default:
        break
      }
    }
  }

  deinit {
    end()
  }

  /// A connection to `endpoint`.
  ///
  /// - Parameters:
  ///   - endpoint: Where the Mac is.
  ///   - parameters: How it connects.
  ///   - kept: What keeps the streams opened on it.
  /// - Returns: The connection, or nil when the caller was cancelled.
  static func to(
    _ endpoint: NWEndpoint,
    using parameters: sending NWParametersBuilder<QUIC>,
    keptBy kept: KeptParts
  ) async -> DialledConnection? {
    let over = Ending()
    guard kept.forGood else {
      return DialledConnection(NetworkConnection(to: endpoint, using: parameters), over: over)
    }
    let (made, hand) = AsyncStream<NetworkConnection<QUIC>>.makeStream()
    // Unstructured: Network's scope, which lives as long as the connection and returns once that is over.
    Task {
      defer { hand.finish() }
      try? await withNetworkConnection(to: endpoint, using: parameters) { connection in
        hand.yield(connection)
        await over.wait()
      }
    }
    var making = made.makeAsyncIterator()
    guard let connection = await making.next() else {
      over.finish()
      return nil
    }
    return DialledConnection(connection, over: over)
  }

  /// What it last waited or failed on, as its state or a lane that couldn't open said: what tells a probe's missing
  /// answer apart.
  var lastTrouble: NWError? {
    trouble.last.withLock { $0 }
  }

  /// Notes why a lane couldn't open, as the connection's own state may not say.
  ///
  /// - Parameter error: What Network said.
  func note(_ error: NWError) {
    trouble.last.withLock { $0 = error }
  }

  /// Makes the handshake alone, opening no stream.
  ///
  /// - Returns: The other Mac's key.
  /// - Throws: ``LinkError/closed`` when the connection ended first, or the caller was cancelled.
  func shake() async throws(LinkError) -> KeyHash {
    _ = connection.start()
    await shaken.wait()
    guard !ending.hasEnded, let key = LinkParameters.peer(of: connection) else {
      throw .closed
    }
    return key
  }

  /// Ends the connection, whatever still holds or reads it, where what it opened is kept for good.
  func end() {
    over.finish()
  }
}
