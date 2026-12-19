import EchoWire

extension LinkDialer {
  /// How a dialled link opens a side stream of its file lane, told what keeps it, which is the link's own keeping: each
  /// within ``LinkParameters/sideLimit``, and held from the moment it opens, so one given up on its way, as one past
  /// its deadline, is let go or kept by the same rule as one whose transfer ended. Generic over the stream, so the
  /// rules are tested without a connection.
  ///
  /// - Parameters:
  ///   - pause: The clock's sleep.
  ///   - open: Opens a stream on the connection; it throws once the connection has ended or the caller was cancelled.
  ///   - alive: Whether a stream and its connection are both still up, asked of the stream, never holding it.
  ///   - start: Starts the side stream on its hold, as its lane byte is sent.
  /// - Returns: What opens one.
  static func sides<Stream: Sendable>(
    pause: @escaping @Sendable (Duration) async throws -> Void,
    open: @escaping @Sendable () async throws -> Stream,
    alive: @escaping @Sendable (Stream) -> Bool,
    start: @escaping @Sendable (SideHold<Stream>) async throws(LinkError) -> SideStream<FileMessage>
  ) -> @Sendable (KeptParts) async throws(LinkError) -> SideStream<FileMessage> {
    { (kept: KeptParts) async throws(LinkError) -> SideStream<FileMessage> in
      try await withDeadline(LinkParameters.sideLimit, failure: .notOpened, pause: pause) {
        () async throws(LinkError) -> SideStream<FileMessage> in
        let hold: SideHold<Stream>
        do {
          hold = .opened(try await open(), keptBy: kept, alive: alive)
        } catch {
          throw .closed
        }
        do throws(LinkError) {
          return try await start(hold)
        } catch {
          hold.release()
          throw error
        }
      }
    }
  }
}
