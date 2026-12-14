import Network

/// Opens a connection's datagram channel once, for every send and receive after. Network opens it only when the other
/// Mac offered datagrams, and otherwise never answers (macOS 27, loopback), so it is waited for a bounded time, and
/// what came of the wait, the channel or none, is kept.
actor DatagramDoor {
  // A channel to a Mac that offered datagrams opened in under a millisecond on loopback; this bounds one that didn't.
  static let limit = Duration.seconds(2)

  private let connection: NetworkConnection<QUIC>
  private var opening: Task<QUIC.Datagrams<QUICDatagram>?, Never>?

  init(_ connection: NetworkConnection<QUIC>) {
    self.connection = connection
  }

  /// The channel, opened the first time it is asked for.
  ///
  /// - Parameter pause: The clock's sleep.
  /// - Returns: The channel, or nil when the other Mac offered none, the connection ended, or it didn't open in time.
  func channel(pause: @escaping @Sendable (Duration) async throws -> Void) async -> QUIC.Datagrams<QUICDatagram>? {
    if let opening {
      return await opening.value
    }
    let connection = connection
    // Unstructured: the one open of the link's channel, awaited by whoever asks while it runs and kept once done; it
    // ends within the limit, as the deadline leaves an open that never answers behind.
    let opening = Task { () -> QUIC.Datagrams<QUICDatagram>? in
      try? await withDeadline(Self.limit, failure: LinkError.notOpened, pause: pause) {
        () async throws(LinkError) -> QUIC.Datagrams<QUICDatagram> in
        do {
          return try await connection.datagrams
        } catch {
          throw .closed
        }
      }
    }
    self.opening = opening
    return await opening.value
  }
}
