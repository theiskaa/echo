import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost
@testable import EchoViewer

extension ViewerAndSharedMacTests {
  @Test("a file dropped as the session starts lands on the oldest Mac a viewer works with, which welcomes once")
  func droppedOnOlderMac() async throws {
    let (viewer, host, close, _, _) = Link.rawPair(
      viewer: KeyHash.sample("Home"),
      host: KeyHash.sample("work"),
      hostReads: OlderBuild.controlKinds,
      hostInputReads: OlderBuild.inputKinds
    )
    let source = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)])
    let target = FileTree()
    let landing = Self.landing(in: target)
    let transfers = Self.transfers(from: source)
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let session = ViewerSession.sample(seal: seal, transfers: transfers)
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    var landed = arrivals.makeAsyncIterator()
    async let watching: Void? = try? {
      _ = try await Admission.enter(
        viewer,
        calling: "work",
        as: "Home",
        device: .mac,
        knowsMac: true,
        pause: ManualClock.never
      ) {
        _ in true
      }
      return try await session.run(viewer, name: "work")
    }()
    // That build welcomes once, then runs its session.
    try await host.welcome(as: "work")
    async let shared: Void? = try? HostSession.run(host, landing: landing, arrived: { name, _ in arrived.yield(name) })
    #expect(await landed.next() == "a.txt")
    #expect(target.node("/in/a.txt") == .file(Data("a".utf8), runs: false))
    close()
    _ = await shared
    _ = await watching
  }
}
