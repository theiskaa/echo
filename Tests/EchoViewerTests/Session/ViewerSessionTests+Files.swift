import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

extension ViewerSessionTests {
  @Test("a drop waiting as the session starts opens no stream before the session there speaks, a second welcome aside")
  func dropWaitsForSharedMac() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let tree = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)])
    let transfers = Transfers(source: tree.source, pause: { _ in }, report: { _ in })
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let clock = ManualClock()
    let session = try makeSession(clock: clock, transfers: transfers) { _ in }
    let opened = Recorder<Int>()
    async let first = Self.firstMessage(of: host.fileStreams(), counting: opened)
    async let run: Link?? = try? session.run(viewer, name: "work")
    try await host.control.send(.welcome(Welcome(name: "work", paired: true)))
    await loopsAsleep(on: clock)
    await settle()
    #expect(opened.all.isEmpty)
    try await host.control.send(.notice(.locked))
    let message = await first
    close()
    _ = await run
    guard case .offer = message else {
      Issue.record("no offer came")
      return
    }
  }

  // The first message on the first stream the viewer opens, counting the streams as they arrive.
  private static func firstMessage(
    of streams: AsyncStream<SideStream<FileMessage>>,
    counting opened: Recorder<Int>
  ) async -> FileMessage? {
    for await stream in streams {
      opened.record(1)
      return try? await stream.next()
    }
    return nil
  }
}
