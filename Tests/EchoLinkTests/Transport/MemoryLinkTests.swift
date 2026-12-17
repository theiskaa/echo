import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@Suite(.timeLimit(.minutes(1)))
struct MemoryLinkTests {
  private let viewerKey = KeyHash.sample("viewer")
  private let hostKey = KeyHash.sample("host")

  @Test("a second read waiting on one memory lane fails, and the first still gets what is sent")
  func secondReadRefused() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    await withKnownIssue("two reads wait on one memory lane at once") {
      try await withThrowingTaskGroup(of: InputMessage.self) { group in
        group.addTask { try await host.input.receive() }
        group.addTask { try await host.input.receive() }
        await #expect(throws: LinkError.closed) {
          try await group.next()
        }
        try await viewer.input.send(.letGo(LetGo()))
        #expect(try await group.next() == .letGo(LetGo()))
      }
    }
  }

  @Test("a file stream opened while the link closes is ended, or never opens")
  func openRacingClose() async {
    for _ in 0..<20_000 {
      let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      let arriving = host.fileStreams()
      let stream = await withTaskGroup(of: SideStream<FileMessage>?.self) { group in
        group.addTask { try? await viewer.openFileStream() }
        group.addTask {
          close()
          return nil
        }
        return await group.reduce(nil) { $0 ?? $1 }
      }
      withExtendedLifetime(arriving) {}
      guard let stream else {
        continue
      }
      await #expect(throws: LinkError.closed) {
        try await stream.send(.done)
      }
    }
  }
}
