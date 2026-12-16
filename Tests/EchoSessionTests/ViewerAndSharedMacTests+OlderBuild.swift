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
    let folder = ArrivalFolder(
      room: { 1 << 40 },
      arrival: { (target.store(at: "/in"), URL(filePath: "/in")) },
      keep: { $0 },
      reveal: { _ in },
      clear: {}
    )
    let landing = Landing(
      folder: folder,
      spot: { _ in DropSpot() },
      save: { _, _ in nil },
      hold: { _ in nil },
      adopt: { _ in nil },
      keep: { KeptItems(unmoved: $0) },
      forget: { _ in }
    )
    let transfers = Transfers(
      source: source.source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: { .zero },
      report: { _ in }
    )
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      device: .mac,
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      transfers: transfers,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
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
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: .still,
      posting: .still,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      landing: landing,
      arrived: { name, _ in arrived.yield(name) }
    )
    #expect(await landed.next() == "a.txt")
    #expect(target.node("/in/a.txt") == .file(Data("a".utf8), runs: false))
    close()
    _ = await shared
    _ = await watching
  }
}
