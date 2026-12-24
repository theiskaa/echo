import EchoWire
import Network
import Synchronization

/// A connection this Mac dials: what Network says of it, the streams opened on it, and its end, which comes as it is
/// told to, or as the last of what holds this goes.
///
/// It is made inside Network's own scope, the only public way to end a connection something still holds, which cancels
/// it as it returns. The streams kept for good below macOS 27 hold theirs (`EndedConnections`), and so does a datagram
/// channel once opened: on macOS 27.0.1 a connection only let go after that stayed for good, and the other Mac heard
/// of no end. A class, as its going ends the connection too.
final class DialledConnection: Sendable {
  // What the connection last waited or failed on. A class, as Network's handler outlives what dialled.
  private final class Trouble: Sendable {
    let last = Mutex<NWError?>(nil)
  }

  /// The connection, not started yet as this is made.
  let connection: NetworkConnection<QUIC>
  /// What keeps every stream opened on it.
  let kept: KeptParts
  /// Fires as this Mac is done with it (``end()``), or once Network says it ended, whichever comes first.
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

  /// Opens a stream, kept from the moment it opens where streams are. The first starts the connection, and waits for
  /// its handshake.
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

  /// Makes the handshake, which brings back the other Mac's key, and tells that Mac nothing more: it asks for a stream,
  /// as that is the safe way to start a connection, and sends nothing on it.
  ///
  /// Never by the connection's own `start()`: the task Network makes for it stops the process when the connection goes
  /// before it has run, as a look given up at once lets it go: 24 of 41,509 given up within a millisecond on macOS 26.2
  /// and 21 of 8,988 on 27.0.1, while none of 205,000 streams asked for and given up as soon did.
  ///
  /// - Returns: The other Mac's key.
  /// - Throws: ``LinkError/closed``, as ``openStream()`` does.
  func shake() async throws(LinkError) -> KeyHash {
    let stream = try await openStream()
    // Unstructured: holds the stream until the connection has ended, which ends the read. Let go before, it is told to
    // the other Mac as it is reset (234 of 2,600 looks, macOS 27.0.1, loopback; held so, 0 of 2,000), and one that ran
    // Echo 0.3.0 on macOS 26.2 was stopped by it once in 4,664 looks.
    Task { _ = try? await stream.receive(atMost: 1) }
    guard let key = LinkParameters.peer(of: connection) else {
      throw .closed
    }
    return key
  }

  /// Ends the connection, whatever still holds or reads it, as soon as nothing is opening on it: Network cancels it a
  /// moment later, as its scope returns.
  /// ``ending`` fires here, as Network says nothing of a connection its own scope ended (0 of 30, macOS 27.0.1).
  func end() {
    openings.close()
    ending.finish()
  }
}
