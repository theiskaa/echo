import Network

/// Opens a connection's datagram channel once, for every send and receive after. Network opens it only when the other
/// Mac offered datagrams, and otherwise never answers (macOS 27, loopback), so it is waited for a bounded time, and
/// what came of the wait, the channel or none, is kept. A caller cancelled while it waits stops waiting at once; the
/// one open goes on for the others.
actor DatagramDoor {
  // A channel to a Mac that offered datagrams opened in under a millisecond on loopback; this bounds one that didn't.
  static let limit = Duration.seconds(2)

  private let connection: NetworkConnection<QUIC>
  private let pause: @Sendable (Duration) async throws -> Void
  private var opening: Task<QUIC.Datagrams<QUICDatagram>?, Never>?
  private var opened: QUIC.Datagrams<QUICDatagram>??

  init(_ connection: NetworkConnection<QUIC>, pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.connection = connection
    self.pause = pause
  }

  /// The channel, opened the first time it is asked for.
  ///
  /// - Returns: The channel, or nil when the other Mac offered none, the connection ended, it didn't open in time, or
  ///   the caller was cancelled.
  func channel() async -> QUIC.Datagrams<QUICDatagram>? {
    if let opened {
      return opened
    }
    let opening = opening ?? start()
    let race = Race<QUIC.Datagrams<QUICDatagram>?>()
    return await withTaskCancellationHandler {
      await withCheckedContinuation { waiting in
        race.wait(waiting)
        // Unstructured: hands this caller the open's outcome, unless its cancellation came first.
        Task { race.settle(await opening.value) }
      }
    } onCancel: {
      race.settle(nil)
    }
  }

  private func start() -> Task<QUIC.Datagrams<QUICDatagram>?, Never> {
    let (connection, pause) = (connection, pause)
    // Unstructured: the one open of the link's channel, kept once done; it ends within the limit, as the deadline
    // leaves an open that never answers behind.
    let opening = Task { () -> QUIC.Datagrams<QUICDatagram>? in
      let channel = try? await withDeadline(Self.limit, failure: LinkError.notOpened, pause: pause) {
        () async throws(LinkError) -> QUIC.Datagrams<QUICDatagram> in
        do {
          return try await connection.datagrams
        } catch {
          throw .closed
        }
      }
      self.keep(channel)
      return channel
    }
    self.opening = opening
    return opening
  }

  private func keep(_ channel: QUIC.Datagrams<QUICDatagram>?) {
    opened = .some(channel)
  }
}
