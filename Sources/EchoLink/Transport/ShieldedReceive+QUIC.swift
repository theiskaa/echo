import Network

extension ShieldedReceive where Stream == QUIC.Stream<QUICStream> {
  // What one read takes at most, dropped as it comes.
  private static var chunk: Int { 65_536 }

  /// How the streams of one connection are read: shielded where they are kept for good, else as Network does.
  ///
  /// - Parameter kept: What keeps the streams.
  init(keptBy kept: KeptParts) {
    self = kept.forGood ? ShieldedReceive(kept: kept) { try await Self.dropChunk(from: $0) } : .plain
  }

  /// Reads what came on a stream and drops it.
  ///
  /// - Parameter stream: The stream.
  /// - Returns: Whether the stream ended.
  /// - Throws: What Network says when the stream failed.
  static func dropChunk(from stream: Stream) async throws -> Bool {
    try await stream.receive(atMost: chunk)
      .metadata
      .endOfStream
  }
}
