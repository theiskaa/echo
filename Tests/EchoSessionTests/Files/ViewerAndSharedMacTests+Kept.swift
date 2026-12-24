import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

extension ViewerAndSharedMacTests {
  // A viewer whose visit sends one file the person asked to be kept, as the session starts.
  private func keeping(on clock: ManualClock = ManualClock()) -> ViewerSession {
    let source = FileTree(["/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false)])
    let transfers = Self.transfers(from: source)
    var drop = FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2)
    drop.kept = true
    transfers.add(drop)
    return ViewerSession.sample(seal: seal, device: .iPhone, clock: clock, transfers: transfers)
  }

  @Test("files asked to be kept are saved in Downloads/Echo on a Mac that keeps them, and placed nowhere")
  func keptOnNewMac() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: KeyHash.sample("work"))
    let target = FileTree()
    let saved = Mutex<[String]>([])
    let placed = Mutex(false)
    var landing = Self.landing(in: target)
    landing.folder.reveal = { _ in placed.withLock { $0 = true } }
    landing.save = { items, _ in
      placed.withLock { $0 = true }
      return KeptItems(moved: [], left: items)
    }
    landing.saveSent = { items in
      saved.withLock { $0 += items.map(\.lastPathComponent) }
      let sent = URL(filePath: "/Downloads/Echo")
      return KeptItems(moved: items.map { sent.appending(path: $0.lastPathComponent) })
    }
    let session = keeping()
    let (arrivals, arrived) = AsyncStream<String>.makeStream()
    var landed = arrivals.makeAsyncIterator()
    // Let in as the door lets every viewer in: welcomed again, before the session.
    try await host.welcomeAgain(as: "work")
    async let watching: Void? = try? session.run(viewer, name: "work")
    async let shared: Void? = try? HostSession.run(host, landing: landing, arrived: { name, _ in arrived.yield(name) })
    #expect(await landed.next() == "a.txt")
    #expect(saved.withLock { $0 } == ["a.txt"])
    #expect(!placed.withLock { $0 })
    close()
    _ = await shared
    _ = await watching
  }

  @Test("files asked to be kept go as dropped, at their place, to a Mac that drops the ask and only answers probes")
  func placedOnOlderMac() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: KeyHash.sample("work"))
    let clock = ManualClock()
    let session = keeping(on: clock)
    async let offered = Self.firstOffer(on: host)
    async let watching: Void? = try? session.run(viewer, name: "work")
    try await host.welcomeAgain(as: "work")
    while try await host.control.receive() != .keepsSentFilesWanted(KeepsSentFilesWanted()) {}
    // As a Mac from before: the ask is dropped, and every probe answered.
    host.answer()
    for _ in 0..<2 {
      await clock.until(asleep: ViewerSession.probeInterval)
      clock.advance(by: ViewerSession.probeInterval)
    }
    let offer = try await offered
    #expect(offer?.purpose == .dropped && offer?.x == 1 && offer?.y == 2)
    close()
    _ = await watching
  }

  // The offer that begins the first transfer the viewer sends on `host`.
  private static func firstOffer(on host: Link) async throws -> FileOffer? {
    var streams = host.fileStreams()
      .makeAsyncIterator()
    guard let stream = await streams.next(), case .offer(let offer) = try await stream.next() else {
      return nil
    }
    return offer
  }
}
