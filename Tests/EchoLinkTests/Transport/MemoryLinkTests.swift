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
    var outcomes: [Result<InputMessage, LinkError>] = []
    try await withKnownIssue("two reads wait on one memory lane at once") {
      outcomes = try await withThrowingTaskGroup(of: Result<InputMessage, LinkError>.self) { group in
        for _ in 0..<2 {
          group.addTask {
            do throws(LinkError) {
              return .success(try await host.input.receive())
            } catch {
              return .failure(error)
            }
          }
        }
        var outcomes: [Result<InputMessage, LinkError>] = []
        if let refused = try await group.next() {
          outcomes.append(refused)
        }
        try await viewer.input.send(.letGo(LetGo()))
        if let read = try await group.next() {
          outcomes.append(read)
        }
        return outcomes
      }
    } matching: { issue in
      issue.comments.map(\.rawValue) == ["Two reads wait on one memory lane at once"]
    }
    #expect(outcomes.first == .failure(.closed))
    #expect(outcomes.last == .success(.letGo(LetGo())))
    #expect(outcomes.count == 2)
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
