import EchoWire
import Foundation
import Network

extension SideStream {
  /// A side stream on a QUIC stream past its lane byte: a header, then exactly its body, until the other Mac ends its
  /// direction between two messages.
  ///
  /// - Parameters:
  ///   - hold: What holds the stream, and lets it go.
  ///   - tally: Counts each message and each direction's end.
  ///   - receiving: How the stream is read. A shielded read given up on hands the stream back to `hold` while it reads
  ///     on, which it does only where the stream is kept for good.
  init(
    holding hold: SideHold<QUIC.Stream<QUICStream>>,
    counting tally: LinkTally,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
  ) {
    self.init(
      send: { (message: Data) async throws(LinkError) in
        guard !hold.isFinished else {
          throw .closed
        }
        try await Self.send(message, on: hold, counting: tally)
      },
      receive: { (longest: Int) async throws(LinkError) -> (kind: UInt8, body: Data)? in
        guard let header = try await Self.read(Framing.headerSize, from: hold, receiving: receiving) else {
          tally.received(0)
          return nil
        }
        let (length, kind) = try LaneStream<Message>.unframe(header, longest: longest)
        guard length > 0 else {
          tally.received(header.count)
          return (kind, Data())
        }
        // The other Mac ended its direction inside a message.
        guard let body = try await Self.read(length, from: hold, receiving: receiving) else {
          throw .garbled
        }
        tally.received(header.count + length)
        return (kind, body)
      },
      finish: { () async throws(LinkError) in
        guard hold.finishing() else {
          return
        }
        try await Self.send(Data(), on: hold, counting: tally, endOfStream: true)
      },
      end: {
        if hold.finishing() {
          try? await Self.send(Data(), on: hold, counting: tally, endOfStream: true)
        }
        hold.release()
      }
    )
  }

  /// Starts a side stream on a QUIC stream this Mac opened, the viewer's side: sends its lane byte.
  ///
  /// - Parameters:
  ///   - hold: What holds the stream, from the moment it opened.
  ///   - tally: Counts what the stream carries, its lane byte first.
  ///   - receiving: How the stream is read.
  /// - Returns: The side stream, its lane byte sent.
  /// - Throws: ``LinkError/closed`` when the connection has ended or the caller was cancelled.
  static func started(
    on hold: SideHold<QUIC.Stream<QUICStream>>,
    counting tally: LinkTally,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
  ) async throws(LinkError) -> SideStream {
    try await send(Data([Message.lane.rawValue]), on: hold, counting: tally)
    return SideStream(holding: hold, counting: tally, receiving: receiving)
  }

  // Sends as `ShieldedSend` does, with the stream only while the send runs, and counts what went.
  private static func send(
    _ data: Data,
    on hold: SideHold<QUIC.Stream<QUICStream>>,
    counting tally: LinkTally,
    endOfStream: Bool = false
  ) async throws(LinkError) {
    try await ShieldedSend.send {
      let sent =
        await hold.lending { stream in
          (try? await stream.send(data, endOfStream: endOfStream)) != nil
        } ?? false
      if sent {
        tally.sent(data.count)
      }
      return sent
    }
  }

  // Exactly `count` bytes, or nil when the other Mac ended its direction before the first of them.
  private static func read(
    _ count: Int,
    from hold: SideHold<QUIC.Stream<QUICStream>>,
    receiving: ShieldedReceive<QUIC.Stream<QUICStream>>
  ) async throws(LinkError) -> Data? {
    guard !hold.hasHeardEnd else {
      return nil
    }
    let received = await hold.lending { stream -> (content: Data, ended: Bool)? in
      do {
        return try await receiving.receive(on: stream) { stream in
          let received = try await stream.receive(exactly: count)
          return (received.content, received.metadata.endOfStream)
        }
      } catch {
        return nil
      }
    }
    guard let (content, ended) = received ?? nil else {
      throw .closed
    }
    if ended {
      hold.heardEnd()
    }
    if content.count == count {
      return content
    }
    // A stream that ended hands back what it had, and a cancelled receive the same: only the end tells them apart.
    guard hold.hasHeardEnd else {
      throw .closed
    }
    guard content.isEmpty else {
      throw .garbled
    }
    return nil
  }
}
