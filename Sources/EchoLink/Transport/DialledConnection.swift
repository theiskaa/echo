import EchoWire
import Network
import Synchronization

/// A connection this Mac dials: what Network says of it, the streams opened on it, and its end, which comes as it is
/// told to, or as the last of what holds this goes.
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
  /// What keeps every stream opened on it.
  let kept: KeptParts
  /// Fires when it ends, whichever Mac ended it.
  let ending = Ending()
  /// What Network is opening on it now, which it stays up for.
  let openings: Openings
  private let trouble = Trouble()

  private init(_ connection: NetworkConnection<QUIC>, keptBy kept: KeptParts, openings: Openings) {
    self.connection = connection
    self.kept = kept
    self.openings = openings
    connection.onStateUpdate { [ending, trouble] _, state in
      LinkParameters.report(state, to: ending)
      switch state {
      case .waiting(let error), .failed(let error):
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
  ///   - pause: The clock's sleep.
  /// - Returns: The connection, or nil when the caller was cancelled.
  static func to(
    _ endpoint: NWEndpoint,
    using parameters: sending NWParametersBuilder<QUIC>,
    keptBy kept: KeptParts,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> DialledConnection? {
    let openings = Openings(pause: pause)
    guard kept.forGood else {
      return DialledConnection(NetworkConnection(to: endpoint, using: parameters), keptBy: kept, openings: openings)
    }
    let (made, hand) = AsyncStream<NetworkConnection<QUIC>>.makeStream()
    // Unstructured: Network's scope, which lives as long as the connection and returns once that is over.
    Task {
      defer { hand.finish() }
      try? await withNetworkConnection(to: endpoint, using: parameters) { connection in
        hand.yield(connection)
        await openings.over.wait()
      }
    }
    var making = made.makeAsyncIterator()
    guard let connection = await making.next() else {
      openings.close()
      return nil
    }
    return DialledConnection(connection, keptBy: kept, openings: openings)
  }

  /// What it last waited or failed on, as its state or a stream that couldn't open said: what tells a look's missing
  /// answer apart.
  var lastTrouble: NWError? {
    trouble.last.withLock { $0 }
  }

  /// Opens a stream, kept from the moment it opens. The first starts the connection, and waits for its handshake.
  ///
  /// - Returns: The stream.
  /// - Throws: ``LinkError/closed`` when the connection ended first, or its opening was given up on (``Openings``).
  func openStream() async throws(LinkError) -> QUIC.Stream<QUICStream> {
    do {
      let stream = try await openings.open { [connection] in try await connection.openStream() }
      kept.keep(stream)
      return stream
    } catch {
      if let error = error as? NWError {
        trouble.last.withLock { $0 = error }
      }
      throw .closed
    }
  }

  /// Makes the handshake alone, as the other Mac sees it: a stream nothing is sent on is told to no one.
  ///
  /// Never by the connection's own `start()`: Network takes it up in tasks of its own, which stop the process when the
  /// connection goes before them, as a look given up at once lets it go: 24 of 41,509 given up within a millisecond on
  /// macOS 26.2 and 21 of 8,988 on 27.0.1, while none of 205,000 streams asked for and given up as soon did.
  ///
  /// - Returns: The other Mac's key.
  /// - Throws: ``LinkError/closed`` when the connection ended first, or the caller was cancelled.
  func shake() async throws(LinkError) -> KeyHash {
    _ = try await openStream()
    guard let key = LinkParameters.peer(of: connection) else {
      throw .closed
    }
    return key
  }

  /// Ends the connection, whatever still holds or reads it, where what it opened is kept for good: Network cancels it a
  /// moment later, as its scope returns.
  func end() {
    openings.close()
    ending.finish()
  }
}
