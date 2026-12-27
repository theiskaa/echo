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

  private static func file(_ data: Data = Data("a".utf8)) -> (FileSource, FileWalk) {
    let source = FileTree(["/d": .folder, "/d/a": .file(data, runs: false)]).source
    return (source, FileWalk([URL(filePath: "/d/a")], source: source))
  }

  private static func start(
    _ opening: FileSending.Opening,
    _ walk: FileWalk,
    on viewer: SideStream<FileMessage>,
    from source: FileSource,
    clock: ManualClock
  ) -> (Task<Void, Never>, Recorder<FileEnd>) {
    let ended = Recorder<FileEnd>()
    // Unstructured: the test advances the clock while the send runs and awaits it before closing both ends.
    let sending = Task {
      let end = await walk.send(opening, on: viewer, from: source, pace: pace(on: clock), lingering: {})
      ended.record(end)
    }
    return (sending, ended)
  }

  private static func waitForQuiet(on clock: ManualClock, ended: Recorder<FileEnd>) async {
    await pass(QuietWatch.looks, on: clock)
    #expect(ended.last == nil)
    await pass(QuietWatch.looks / 2, on: clock) { ended.last != nil }
    await eventually { ended.last != nil }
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
    let (source, walk) = Self.file()
    let offer = try walk.dropOffer()
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    async let sent = walk.send(
      .offer(offer),
      on: viewer,
      from: source,
      pace: Self.pace(on: clock),
      lingering: {}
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
    let (source, walk) = Self.file()
    let large = try #require(FileOffer(purpose: .dropped, items: 1, bytes: 120_000_000_000, name: "a"))
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let resume = try #require(FileResume(offer: large))
    let (resuming, ended) = Self.start(.resume(resume), walk, on: viewer, from: source, clock: clock)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: ComeBack.tries + FileSending.quietLimit)
    await eventually { clock.sleeping == 1 }
    #expect(ended.last == nil)
    clock.advance(by: FileSending.quietLimit(for: large.bytes) - FileSending.quietLimit)
    await resuming.value
    #expect(ended.last == .dropped)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver that gives no credit back for the quiet limit cuts the transfer, to be taken up again")
  func creditNeverComes() async throws {
    let (source, walk) = Self.file(.noise(300_000))
    let offer = try walk.dropOffer()
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let (sending, ended) = Self.start(.offer(offer), walk, on: viewer, from: source, clock: clock)
    _ = try await host.next()
    try await host.send(.accept)
    var read = 0
    // A stream that ends before it gave them all fails the test at once.
    while read < FileCredit.window - FileData.longest {
      guard case .data(let data) = try #require(await host.next()) else {
        continue
      }
      read += SideCredit.cost(of: .data(data))
    }
    // Silent for the whole limit is not yet quiet; a few looks after, it is, never a second limit later.
    await Self.waitForQuiet(on: clock, ended: ended)
    await sending.value
    #expect(ended.last == .cut)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver that never says what became of a transfer sent whole leaves it unanswered once its time passes")
  func lastWordNeverComes() async throws {
    let (source, walk) = Self.file()
    let offer = try walk.dropOffer()
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let (sending, ended) = Self.start(.offer(offer), walk, on: viewer, from: source, clock: clock)
    _ = try await host.next()
    try await host.send(.accept)
    while let message = try await host.next(), message != .done {}
    // The limit and the time to place the file's byte are not yet quiet; a few looks after, it is.
    await Self.waitForQuiet(on: clock, ended: ended)
    await sending.value
    #expect(ended.last == .unanswered)
    await host.end()
    await viewer.end()
  }

  @Test("a receiver's last word read while the sender gives up on it, the quiet limit past, still says how it ended")
  func lastWordWhileGivingUp() async throws {
    let (source, walk) = Self.file()
    let offer = try walk.dropOffer()
    let (viewer, host, _) = SideStream<FileMessage>.memoryPair()
    let clock = ManualClock()
    let lingering = Recorder<Void>()
    async let sent = FileSending.send(
      walk,
      opening: .offer(offer),
      on: viewer,
      source: source,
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
