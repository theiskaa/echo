import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

/// A receiver that says nothing holds a sender no longer than the quiet limit.
@Suite(.timeLimit(.minutes(1)))
struct FileQuietTests {
  private static func offer(_ walk: FileWalk) throws -> FileOffer {
    try #require(
      FileOffer(purpose: .dropped, items: UInt32(walk.items.count), bytes: walk.bytes, name: walk.roots.first ?? "")
    )
  }

  // Pieces as large as they come, with no wait between them, and the quiet limit waited out on `clock`.
  private static func pace(on clock: ManualClock) -> FileSending.Pace {
    FileSending.Pace(
      piece: { FileData.longest },
      sent: { _ in 0 },
      wait: { _ in },
      quiet: { try await clock.sleep(for: $0) }
    )
  }

  // Moves `clock` on by the quiet limit each time something sleeps on it, until `done` says so.
  private static func passQuiet(on clock: ManualClock, until done: () -> Bool) async {
    while !done() {
      await eventually { clock.sleeping > 0 || done() }
      clock.advance(by: FileSending.quietLimit)
    }
  }

  @Test("an offer the receiver never answers ends as dropped once the quiet limit passes")
  func offerNeverAnswered() async throws {
    let source = FileTree(["/d": .folder, "/d/a": .file(Data("a".utf8), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a")], source: source.source)
    let offer = try Self.offer(walk)
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    async let sent = FileSending.send(
      walk,
      as: offer,
      on: viewer,
      source: source.source,
      pace: Self.pace(on: clock),
      cancelling: { _ in },
      lingering: {},
      progress: { _ in }
    )
    guard case .offer = try await host.next() else {
      Issue.record("no offer came")
      return
    }
    await eventually { clock.sleeping == 1 }
    clock.advance(by: FileSending.quietLimit)
    #expect(await sent == .dropped)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver that gives no credit back for the quiet limit cuts the transfer, to be taken up again")
  func creditNeverComes() async throws {
    let source = FileTree(["/d": .folder, "/d/a": .file(.noise(300_000), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a")], source: source.source)
    let offer = try Self.offer(walk)
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let ended = Mutex<FileEnd?>(nil)
    let sending = Task {
      let end = await FileSending.send(
        walk,
        as: offer,
        on: viewer,
        source: source.source,
        pace: Self.pace(on: clock),
        cancelling: { _ in },
        lingering: {},
        progress: { _ in }
      )
      ended.withLock { $0 = end }
    }
    _ = try await host.next()
    try await host.send(.accept)
    var read = 0
    while read < FileCredit.window - FileData.longest {
      guard case .data(let data) = try await host.next() else {
        continue
      }
      read += SideCredit.cost(of: .data(data))
    }
    await Self.passQuiet(on: clock) { ended.withLock { $0 } != nil }
    await sending.value
    #expect(ended.withLock { $0 } == .cut)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver that never says what became of a transfer sent whole cuts it once the quiet limit passes")
  func lastWordNeverComes() async throws {
    let source = FileTree(["/d": .folder, "/d/a": .file(Data("a".utf8), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a")], source: source.source)
    let offer = try Self.offer(walk)
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let ended = Mutex<FileEnd?>(nil)
    let sending = Task {
      let end = await FileSending.send(
        walk,
        as: offer,
        on: viewer,
        source: source.source,
        pace: Self.pace(on: clock),
        cancelling: { _ in },
        lingering: {},
        progress: { _ in }
      )
      ended.withLock { $0 = end }
    }
    _ = try await host.next()
    try await host.send(.accept)
    while let message = try await host.next(), message != .done {}
    await Self.passQuiet(on: clock) { ended.withLock { $0 } != nil }
    await sending.value
    #expect(ended.withLock { $0 } == .cut)
    await host.end()
    await viewer.end()
  }

  @Test("a wait is told quiet only once a whole limit passed with nothing heard and no new wait begun")
  func quietOnlyAfterAWholeLimit() async {
    let watch = QuietWatch()
    let clock = ManualClock()
    let told = Mutex<[Int]>([])
    watch.begin()
    let watching = Task {
      await watch.watch(every: .seconds(30), pause: { try await clock.sleep(for: $0) }) { count in
        told.withLock { $0.append(count) }
      }
    }
    await eventually { clock.sleeping == 1 }
    watch.heard()
    clock.advance(by: .seconds(30))
    // Woken, the watch looked and sleeps again.
    await eventually { clock.sleeping == 1 }
    #expect(told.withLock { $0 }.isEmpty)
    clock.advance(by: .seconds(30))
    await eventually { !told.withLock { $0 }.isEmpty }
    #expect(told.withLock { $0 } == [2])
    #expect(watch.isQuiet(2))
    watch.end()
    #expect(!watch.isQuiet(2))
    watching.cancel()
    await watching.value
  }
}
