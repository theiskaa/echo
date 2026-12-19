import EchoLink
import EchoWire
import Foundation

extension LaneStream {
  /// Two ends of one lane in memory, for testing the two sides of a session against each other.
  ///
  /// - Parameter reads: Called with the longest body each receive accepts, on either end.
  /// - Returns: The ends, each receiving what the other sends, and a function that ends the lane for both.
  public static func memoryPair(
    reads: @escaping @Sendable (Int) -> Void = { _ in }
  ) -> (LaneStream, LaneStream, close: @Sendable () -> Void) {
    let lane = rawPair(reads: reads)
    return (lane.first, lane.second, lane.close)
  }

  /// Two ends of one lane in memory, as ``memoryPair(reads:)``, each reading only the kinds it is given, as a build of
  /// another time did, and with a way to put a message's bytes toward either end as they are, as a later build might
  /// send a kind this one doesn't read.
  ///
  /// - Parameters:
  ///   - reads: Called with the longest body each receive accepts, on either end.
  ///   - firstReads: The kinds the first end reads; any other is refused as garbled, as a build without it refused
  ///     it. Every kind when nil.
  ///   - secondReads: The same, for the second end.
  /// - Returns: The ends, a function that ends the lane for both, and two that put a framed message's bytes toward
  ///   the first end and the second.
  public static func rawPair(
    reads: @escaping @Sendable (Int) -> Void = { _ in },
    firstReads: Set<UInt8>? = nil,
    secondReads: Set<UInt8>? = nil
  ) -> (
    first: LaneStream,
    second: LaneStream,
    close: @Sendable () -> Void,
    toFirst: @Sendable (Data) throws(LinkError) -> Void,
    toSecond: @Sendable (Data) throws(LinkError) -> Void
  ) {
    let forward = MemoryPipe()
    let backward = MemoryPipe()
    let close: @Sendable () -> Void = {
      forward.close()
      backward.close()
    }
    return (
      end(sending: forward, receiving: backward, reads: reads, kinds: firstReads),
      end(sending: backward, receiving: forward, reads: reads, kinds: secondReads),
      close,
      { (bytes: Data) throws(LinkError) in try backward.put(bytes) },
      { (bytes: Data) throws(LinkError) in try forward.put(bytes) }
    )
  }

  private static func end(
    sending: MemoryPipe,
    receiving: MemoryPipe,
    reads: @escaping @Sendable (Int) -> Void,
    kinds: Set<UInt8>?
  ) -> LaneStream {
    LaneStream(
      send: { (message: Data) async throws(LinkError) in
        try sending.put(message)
      },
      receive: { (longest: Int) async throws(LinkError) -> (kind: UInt8, body: Data) in
        reads(longest)
        let message = try await receiving.take {
          receiving.close()
          sending.close()
        }
        let (length, kind) = try unframe(message.prefix(Framing.headerSize), longest: longest)
        guard message.count == Framing.headerSize + length, kinds?.contains(kind) ?? true else {
          throw .garbled
        }
        return (kind, message.dropFirst(Framing.headerSize))
      }
    )
  }
}
