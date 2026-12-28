import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@Suite(.timeLimit(.minutes(1)))
struct LaneStreamTests {
  @Test("a message longer than the limit asked for is refused, as before two Macs are paired")
  func limit() async throws {
    let (viewer, host, _) = LaneStream<ControlMessage>.memoryPair()
    try await viewer.send(.hello(Hello(name: String(repeating: "a", count: 200), device: .mac)))
    await #expect(throws: LinkError.garbled) {
      try await host.receive(longest: 64)
    }
  }

  @Test("a closed lane ends a waiting receive instead of hanging")
  func closed() async {
    let (_, host, close) = LaneStream<InputMessage>.memoryPair()
    let result = await withTaskGroup(of: Result<InputMessage, LinkError>.self) { group in
      group.addTask {
        do throws(LinkError) {
          return .success(try await host.receive())
        } catch {
          return .failure(error)
        }
      }
      close()
      return await group.next()
    }
    #expect(result == .failure(.closed))
  }

  @Test("a receive that is cancelled ends the lane, as it ends a QUIC stream")
  func cancelledReceive() async throws {
    let (viewer, host, _) = LaneStream<ControlMessage>.memoryPair()
    let waiting = Task {
      try await host.receive()
    }
    waiting.cancel()
    _ = try? await waiting.value
    await #expect(throws: LinkError.closed) {
      try await viewer.send(.hello(Hello(name: "Home", device: .mac)))
    }
  }

  @Test(
    "a first message of another version says whether the other Mac's Echo is newer or older",
    arguments: [
      (WireVersion.current + 1, true),
      (WireVersion.current - 1, false),
    ]
  )
  func otherVersion(version: UInt16, newer: Bool) async {
    var bytes = ControlMessage.welcome(Welcome(name: "work", paired: false))
      .encoded()
    bytes[Framing.headerSize + 4] = UInt8(version)
    let welcome = bytes
    let lane = LaneStream<ControlMessage>(
      send: { _ in },
      receive: { _ in (welcome[4], welcome.dropFirst(Framing.headerSize)) }
    )
    await #expect(throws: LinkError.otherVersion(newer: newer)) {
      try await lane.receive()
    }
  }

  // A lane that reads these messages, each a kind and a body, then ends.
  private static func scripted<Message>(
    _ messages: [(UInt8, Data)],
    as _: Message.Type = ControlMessage.self
  ) -> LaneStream<Message> {
    let waiting = Mutex(messages)
    return LaneStream<Message>(
      send: { _ in },
      receive: { _ throws(LinkError) in
        guard let next = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          throw .closed
        }
        return next
      }
    )
  }

  @Test("a session's reader drops a kind a later build added, counts it and reads on, as the handshake's refuses it")
  func laterKind() async throws {
    let welcome = ControlMessage.welcome(Welcome(name: "work", paired: true))
    let bytes = welcome.encoded()
    let later = (UInt8(200), Data([1, 2, 3]))
    let known = (bytes[4], Data(bytes.dropFirst(Framing.headerSize)))
    let session = Self.scripted([later, known])
    let handshake = Self.scripted([later, known])
    var dropped = 0
    #expect(try await session.receiveKnown(dropped: &dropped) == welcome)
    #expect(dropped == 1)
    await #expect(throws: LinkError.garbled) {
      try await handshake.receive()
    }
  }

  @Test("a session's reader refuses a kind it reads whose body isn't one")
  func knownKindBadBody() async {
    let session = Self.scripted([(11, Data([0]))])
    await #expect(throws: LinkError.garbled) {
      var dropped = 0
      _ = try await session.receiveKnown(dropped: &dropped)
    }
  }

  @Test("the input, video and file lanes refuse a kind a later build added, as no reader of theirs skips one")
  func otherLanesStrict() async {
    let later = (UInt8(200), Data([1, 2, 3]))
    let input = InputMessage.frameAck(FrameAck(id: 1, received: 2))
    let frame = Frame.picture()
    let accept = FileMessage.accept
    await #expect(throws: LinkError.garbled) {
      try await Self.scripted([later, Self.split(input.encoded())], as: InputMessage.self)
        .receive()
    }
    await #expect(throws: LinkError.garbled) {
      try await Self.scripted([later, Self.split(frame.encoded())], as: Frame.self)
        .receive()
    }
    let waiting = Mutex([later, Self.split(accept.encoded())])
    let file = SideStream<FileMessage>(
      send: { _ in },
      receive: { _ in waiting.withLock { $0.isEmpty ? nil : $0.removeFirst() } },
      finish: {},
      end: {}
    )
    await #expect(throws: LinkError.garbled) {
      try await file.next()
    }
  }

  // A framed message's kind and body, as a lane's reader is handed them.
  private static func split(_ bytes: Data) -> (UInt8, Data) {
    (bytes[bytes.startIndex + 4], Data(bytes.dropFirst(Framing.headerSize)))
  }
}
