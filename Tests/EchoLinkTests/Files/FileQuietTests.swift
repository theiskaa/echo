import EchoTestClock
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
      now: { .zero },
      quiet: { try await clock.sleep(for: $0) }
    )
  }

  // One look of the watch on the receiver.
  private static let look = FileSending.quietLimit / QuietWatch.looks

  // Moves `clock` on a look at a time, each once the watch sleeps again, `looks` times or until `done` says so.
  private static func pass(_ looks: Int, on clock: ManualClock, until done: () -> Bool = { false }) async {
    for _ in 0..<looks where !done() {
      await eventually { clock.sleeping > 0 || done() }
      clock.advance(by: look)
    }
  }

  @Test("an offer the receiver never answers still waits a moment before the quiet limit, and is dropped exactly at it")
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
    await clock.until(asleep: FileSending.quietLimit)
    clock.advance(by: FileSending.quietLimit - .nanoseconds(1))
    #expect(clock.sleeping == 1)
    clock.advance(by: .nanoseconds(1))
    #expect(await sent == .dropped)
    await host.end()
    await viewer.end()
  }

  @Test("a resume waits as long as the receiver waits for one under way, and a large transfer's read, then is dropped")
  func largeResumeWaitsToBeRead() async throws {
    let source = FileTree(["/d": .folder, "/d/a": .file(Data("a".utf8), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a")], source: source.source)
    let large = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 120_000_000_000, name: "a"))
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let ended = Mutex<FileEnd?>(nil)
    let resuming = Task {
      let end = await FileSending.resume(
        walk,
        as: FileResume(offer: large),
        on: viewer,
        source: source.source,
        pace: Self.pace(on: clock),
        cancelling: { _ in },
        lingering: {},
        progress: { _ in }
      )
      ended.withLock { $0 = end }
    }
    await eventually { clock.sleeping == 1 }
    clock.advance(by: ComeBack.tries + FileSending.quietLimit)
    await eventually { clock.sleeping == 1 }
    #expect(ended.withLock { $0 } == nil)
    clock.advance(by: FileSending.quietLimit(for: large.bytes) - FileSending.quietLimit)
    await resuming.value
    #expect(ended.withLock { $0 } == .dropped)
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
    // Silent for the whole limit is not yet quiet; a few looks after, it is, never a second limit later.
    await Self.pass(QuietWatch.looks, on: clock)
    #expect(ended.withLock { $0 } == nil)
    await Self.pass(QuietWatch.looks / 2, on: clock) { ended.withLock { $0 } != nil }
    await eventually { ended.withLock { $0 } != nil }
    await sending.value
    #expect(ended.withLock { $0 } == .cut)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver that never says what became of a transfer sent whole leaves it unanswered once its time passes")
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
    // The limit and the time to place the file's byte are not yet quiet; a few looks after, it is.
    await Self.pass(QuietWatch.looks, on: clock)
    #expect(ended.withLock { $0 } == nil)
    await Self.pass(QuietWatch.looks / 2, on: clock) { ended.withLock { $0 } != nil }
    await eventually { ended.withLock { $0 } != nil }
    await sending.value
    #expect(ended.withLock { $0 } == .unanswered)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver's last word read while the sender gives up on it, the quiet limit past, still says how it ended")
  func lastWordWhileGivingUp() async throws {
    let source = FileTree(["/d": .folder, "/d/a": .file(Data("a".utf8), runs: false)])
    let walk = FileWalk([URL(filePath: "/d/a")], source: source.source)
    let offer = try Self.offer(walk)
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let lingering = Recorder<Void>()
    async let sent = FileSending.send(
      walk,
      as: offer,
      on: viewer,
      source: source.source,
      pace: Self.pace(on: clock),
      cancelling: { _ in },
      lingering: {
        lingering.record(())
        try? await ManualClock.never(.seconds(1))
      },
      progress: { _ in }
    )
    _ = try await host.next()
    try await host.send(.accept)
    while let message = try await host.next(), message != .done {}
    await Self.pass(QuietWatch.looks * 2, on: clock) { lingering.all.count == 1 }
    await eventually { lingering.all.count == 1 }
    let landing = FileLanding(outcome: .onClipboard, name: "a")
    try await host.send(.landed(landing))
    try await host.finish()
    #expect(await sent == .landed(landing))
    await host.end()
    await viewer.end()
  }

  @Test("a wait is told quiet only once a whole limit passed with nothing heard, a look at a time")
  func quietOnlyAfterAWholeLimit() async {
    let watch = QuietWatch(limit: .seconds(30))
    let clock = ManualClock()
    let told = Mutex<[Int]>([])
    let watching = Task {
      await watch.watch(pause: { try await clock.sleep(for: $0) }) { count in
        told.withLock { $0.append(count) }
      }
    }
    await eventually { clock.sleeping == 1 }
    watch.begin()
    // Each look moves the clock five seconds; something heard at fifteen seconds puts the wait's thirty after it.
    for look in 1...9 {
      clock.advance(by: .seconds(5))
      await eventually { clock.sleeping == 1 }
      if look == 3 {
        watch.heard()
      }
    }
    #expect(told.withLock { $0 }.isEmpty)
    clock.advance(by: .seconds(5))
    await eventually { !told.withLock { $0 }.isEmpty }
    #expect(told.withLock { $0 } == [2])
    #expect(watch.isQuiet(2))
    watch.end()
    #expect(!watch.isQuiet(2))
    watching.cancel()
    await watching.value
  }
}
