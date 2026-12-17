import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Fetches of what the other Mac offered, against a shared Mac played by hand on the other end of a link in memory.
// A wait for what never comes is cancelled at the time limit, which fails the test that waited.
@Suite(.timeLimit(.minutes(1)))
struct FetchesTests {
  let keys = (
    viewer: KeyHash.sample("viewer"),
    host: KeyHash.sample("host")
  )
  private static let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2])
  static let tree = FileTree([
    "/d": .folder, "/d/report.pdf": .file(Data("%PDF".utf8), runs: false),
    "/d/movie.mov": .file(.noise(300_000), runs: false),
  ])
  static let wide = FileSending.Pace(
    piece: { FileData.longest },
    sent: { _ in 0 },
    wait: { _ in },
    now: { .zero },
    quiet: ManualClock.never
  )
  static let never: @Sendable () async -> Void = { try? await ManualClock.never(.seconds(1)) }

  // What the shared Mac offered of these files: number 1.
  static func offered(_ files: [String], picture: Data? = nil) throws -> FilesOffered {
    if let picture {
      return try #require(
        FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: UInt64(picture.count), name: "Picture.png")
      )
    }
    let walk = FileWalk(files.map { URL(filePath: $0) }, source: tree.source)
    return try #require(
      FilesOffered(
        id: 1,
        purpose: .pastedFiles,
        items: UInt32(walk.items.count),
        bytes: walk.bytes,
        name: walk.roots.first ?? ""
      )
    )
  }

  // The shared Mac's side of a fetch: reads it, then sends what was offered as any sender does, or the picture.
  static func send(
    _ offered: FilesOffered,
    picture: Data? = nil,
    on stream: SideStream<FileMessage>
  ) async throws -> FileEnd {
    guard case .fetch(let fetch) = try await stream.next(), fetch.id == offered.id else {
      return .dropped
    }
    let url = URL(filePath: picture == nil ? "/d/\(offered.name)" : "/Picture.png")
    let source = picture.map { FileSource.bytes($0, at: url) } ?? tree.source
    let walk = FileWalk([url], source: source)
    let offer = try #require(
      FileOffer(purpose: offered.purpose, items: offered.items, bytes: offered.bytes, name: offered.name)
    )
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: source,
      pace: wide,
      cancelling: { _ in },
      lingering: never,
      progress: { _ in }
    )
    await stream.end()
    return end
  }

  static func ended(_ reports: Told<FetchReport?>) -> FileEnd? {
    guard case .ended(let end) = reports.last??.stage else {
      return nil
    }
    return end
  }

  @Test("what arrived whole is kept, then put on the clipboard, then answered")
  func landed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 7)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "report.pdf")))
    #expect(fake.events.all == ["keep", "copy", "placed"])
    #expect(fake.copied.last?.files == .files([URL(filePath: "/kept/report.pdf")]))
    #expect(fake.copied.last?.since == 7)
    #expect(fake.tree.node("/in/report.pdf") == .file(Data("%PDF".utf8), runs: false))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == end)
  }

  @Test("a copy made here meanwhile is left alone, and the files are shown instead")
  func copiedMeanwhile() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    fake.takes.withLock { $0 = false }
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 7)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(end == .landed(FileLanding(outcome: .shown, name: "report.pdf")))
    #expect(fake.events.all == ["keep", "copy", "reveal"])
  }

  @Test("a picture is put on the clipboard as it came, and one that isn't a PNG never is")
  func picture() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let png = try Self.offered([], picture: Self.png)
    fetches.letGo(since: 0)
    fetches.offer(png, from: session, writes: true)
    let landed = try await Self.send(png, picture: Self.png, on: try #require(await streams.next()))
    #expect(landed == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(fake.copied.last?.files == .picture(Self.png))
    let other = Data("not a picture".utf8)
    fetches.letGo(since: 0)
    fetches.offer(try Self.offered([], picture: other), from: session, writes: true)
    let refused = try await Self.send(
      try Self.offered([], picture: other),
      picture: other,
      on: try #require(await streams.next())
    )
    #expect(refused == .failed(.badEntry))
    #expect(fake.copied.all.count == 1)
    #expect(fake.events.all == ["copy", "placed"])
  }

  @Test("a refusal ends the fetch with nothing kept, and nothing is tried again")
  func refused() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    do {
      // Cancelled and waited for as this block ends, however it ends, once the link is closed.
      async let _: Void = fetches.serve(viewer, as: session)
      defer { close() }
      fetches.letGo(since: 0)
      fetches.offer(try Self.offered(["/d/report.pdf"]), from: session, writes: true)
      let stream = try #require(await streams.next())
      _ = try await stream.next()
      try await stream.send(.refuse(.locked))
      await reports.until { Self.ended(reports) != nil }
      #expect(Self.ended(reports) == .refused(.locked))
      #expect(fake.events.all.isEmpty)
      await stream.end()
    }
    let ends = reports.all.filter { if case .ended = $0?.stage { true } else { false } }
    #expect(ends.count == 1)
  }

  @Test("a fetch under way when the link drops fails, and so does an offer still waiting to be asked")
  func linkDrops() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    do {
      // Cancelled and waited for as this block ends, however it ends, once the link is closed.
      async let _: Void = fetches.serve(viewer, as: session)
      defer { close() }
      fetches.letGo(since: 0)
      fetches.offer(try Self.offered(["/d/report.pdf"]), from: session, writes: true)
      let stream = try #require(await streams.next())
      _ = try await stream.next()
      close()
      await reports.until { Self.ended(reports) != nil }
      #expect(Self.ended(reports) == .dropped)
      let big = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a"))
      fetches.letGo(since: 0)
      fetches.offer(big, from: session, writes: true)
    }
    #expect(reports.last??.stage == .ended(.dropped))
    #expect(fake.events.all.isEmpty)
  }

  @Test("leaving cancels what the person asked for, and what came by itself goes on until it has come")
  func leaving() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/movie.mov"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let stream = try #require(await streams.next())
    fetches.leave()
    async let settled: Void = fetches.settled()
    #expect(try await Self.send(offered, on: stream) == .landed(FileLanding(outcome: .onClipboard, name: "movie.mov")))
    await settled
    let big = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a"))
    fetches.letGo(since: 0)
    fetches.offer(big, from: session, writes: true)
    fetches.bring(since: 0)
    let asked = try #require(await streams.next())
    _ = try await asked.next()
    try await asked.send(
      .offer(try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a")))
    )
    #expect(try await asked.next() == .accept)
    fetches.leave()
    var told: FileMessage?
    while let message = try await asked.next() {
      told = message
    }
    #expect(told == .failed(.cancelled))
    await asked.end()
  }

  @Test("a cancel before the other Mac answers tells it at once, and one that never answers is given 5 s")
  func noAnswer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let clock = ManualClock()
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    let fetches = Fetches(bringing: fake.bringing, pause: pause, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let cancelled = try #require(await streams.next())
    _ = try await cancelled.next()
    fetches.cancel()
    #expect(try await cancelled.next() == .failed(.cancelled))
    // Told, the other Mac ends its side, which lets the cancel finish.
    await cancelled.end()
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let silent = try #require(await streams.next())
    _ = try await silent.next()
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .seconds(5))
    await reports.until { reports.all.count == 4 }
    #expect(Self.ended(reports) == .notOpened)
    await silent.end()
  }

  @Test(
    "a fetch cancelled while it comes gives a sender that never ends its side exactly ten seconds, not a moment less"
  )
  func graceAfterCancel() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let clock = ManualClock()
    let fetches = Fetches(
      bringing: fake.bringing,
      pause: { try await clock.sleep(for: $0) },
      elapsed: { .zero },
      report: reports.record
    )
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends.
    async let _: Void = fetches.serve(viewer, as: session)
    let offered = try Self.offered(["/d/movie.mov"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    let offer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: offered.bytes, name: offered.name))
    try await stream.send(.offer(offer))
    #expect(try await stream.next() == .accept)
    let place = try #require(WirePath(["movie.mov"]))
    let entry = try #require(FileEntry(path: place, changed: 0, item: .file(size: offered.bytes, runs: false)))
    try await stream.send(.entry(entry))
    try await stream.send(.data(try #require(FileData(Data(count: 3_000)))))
    // Taken, so the fetch's read waits on a sender that sends nothing more.
    await reports.until { reports.last??.stage == .getting(taken: 3_000, of: offered.bytes) }
    fetches.cancel()
    #expect(try await stream.next() == .failed(.cancelled))
    // Told, the shared Mac never ends its side: the fetch waits for it, then gives it up.
    await clock.until(asleep: .seconds(10))
    clock.advance(by: .seconds(10) - .nanoseconds(1))
    #expect(clock.sleeping == 1)
    #expect(Self.ended(reports) == nil)
    clock.advance(by: .nanoseconds(1))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    await stream.end()
    close()
  }

  @Test("a cancel before a silent Mac answers tells it, ends this side, and gives up when the 5 s to answer are over")
  func cancelSilent() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let clock = ManualClock()
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    let fetches = Fetches(bringing: fake.bringing, pause: pause, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends.
    async let _: Void = fetches.serve(viewer, as: session)
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let silent = try #require(await streams.next())
    _ = try await silent.next()
    await eventually { clock.sleeping == 1 }
    fetches.cancel()
    #expect(try await silent.next() == .failed(.cancelled))
    #expect(try await silent.next() == nil)
    // The time to answer and the time given to end its side both run; the first over ends the wait.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: .seconds(5) - .nanoseconds(1))
    #expect(Self.ended(reports) == nil)
    clock.advance(by: .nanoseconds(1))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    await silent.end()
    close()
  }
}
