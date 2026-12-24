import Network

extension DatagramDoor where Channel == QUIC.Datagrams<QUICDatagram> {
  /// A channel to a Mac that offered datagrams opened in under a millisecond on loopback; this bounds one that didn't.
  static var limit: Duration { .seconds(2) }

  /// A door to a QUIC connection's datagram channel. Network opens it only when the other Mac offered datagrams, and
  /// otherwise never answers (macOS 27, loopback), so it is waited for a bounded time: the door answers within the
  /// limit, and the open it leaves behind is given up a second later (``Openings``).
  ///
  /// - Parameters:
  ///   - connection: The connection.
  ///   - openings: What the channel opens through.
  ///   - pause: The clock's sleep, which bounds the open.
  init(
    _ connection: NetworkConnection<QUIC>,
    through openings: Openings,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) {
    self.init {
      try? await withDeadline(Self.limit, failure: LinkError.notOpened, pause: pause) {
        () async throws(LinkError) -> QUIC.Datagrams<QUICDatagram> in
        do {
          return try await openings.open { try await connection.datagrams }
        } catch {
          throw .closed
        }
      }
    }
  }
}
