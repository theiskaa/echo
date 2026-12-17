import EchoWire
import Foundation
import Network

extension LaneStream {
  /// A lane on a QUIC stream past its lane byte: a header, then exactly its body, each message counted by `tally`.
  ///
  /// - Parameters:
  ///   - stream: The stream.
  ///   - tally: Counts each message.
  ///   - receiving: How the stream is read.
  init(
    stream: QUIC.Stream<QUICStream>,
    counting tally: LinkTally,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
  ) {
    self.init(
      send: { (message: Data) async throws(LinkError) in
        try await ShieldedSend.send(message, on: stream, counting: tally)
      },
      receive: { (longest: Int) async throws(LinkError) -> (kind: UInt8, body: Data) in
        let header = try await Self.read(Framing.headerSize, from: stream, receiving: receiving)
        let (length, kind) = try Self.unframe(header, longest: longest)
        let body = length == 0 ? Data() : try await Self.read(length, from: stream, receiving: receiving)
        tally.received(header.count + length)
        return (kind, body)
      }
    )
  }

  private static func read(
    _ count: Int,
    from stream: QUIC.Stream<QUICStream>,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
  ) async throws(LinkError) -> Data {
    let content = try await receiving.receive(on: stream) { stream in
      try await stream.receive(exactly: count)
        .content
    }
    // A stream that ended, or a receive that was cancelled, hands back what it had: the lane is over.
    guard content.count == count else {
      throw .closed
    }
    return content
  }
}
