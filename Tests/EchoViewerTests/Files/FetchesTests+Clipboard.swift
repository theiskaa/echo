import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Pictures that come by themselves meeting the person's cancel and a newer copy, at the moment of the clipboard.
extension FetchesTests {
  private static let first = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1])
  private static let second = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 2])

  private static func picture(_ id: UInt32, _ bytes: Data) throws -> FilesOffered {
    try #require(
      FilesOffered(id: id, purpose: .pastedPicture, items: 1, bytes: UInt64(bytes.count), name: "Picture.png")
    )
  }

  @Test("a cancel that comes once the picture arrived, before the clipboard took it, leaves the clipboard alone")
  func cancelBeforeClipboard() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    fake.beforeClaim.withLock { $0 = { fetches.cancel() } }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.picture(1, Self.first)
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(offered, picture: Self.first, on: try #require(await streams.next()))
    #expect(end == .failed(.cancelled))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    #expect(!fake.events.all.contains("placed"))
  }

  @Test("a cancel once files are kept, before the clipboard took them, shows nothing and tells the other Mac so")
  func cancelFilesBeforeClipboard() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    fake.beforeClaim.withLock { $0 = { fetches.cancel() } }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(end == .failed(.cancelled))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    #expect(fake.events.all == ["keep", "copy"])
  }

  @Test("a cancel once files are kept, with a copy made here since, shows nothing in Finder and tells the other Mac so")
  func cancelFilesBeforeFinder() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    fake.takes.withLock { $0 = false }
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    fake.beforeClaim.withLock { $0 = { fetches.cancel() } }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let end = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(end == .failed(.cancelled))
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    #expect(fake.events.all == ["keep", "copy"])
  }

  @Test("a newer picture offered while an older one still comes stops the older, and only the newer is pasted here")
  func newerPictureWins() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let older = try Self.picture(1, Self.first)
    fetches.letGo(since: 5)
    fetches.offer(older, from: session, writes: true)
    // The older one is asked for, offered and taken, and nothing of it comes yet.
    let slow = try #require(await streams.next())
    _ = try await slow.next()
    try await slow.send(
      .offer(try #require(FileOffer(purpose: .pastedPicture, items: 1, bytes: 9, name: "Picture.png")))
    )
    #expect(try await slow.next() == .accept)
    fetches.letGo(since: 5)
    let newer = try Self.picture(2, Self.second)
    fetches.offer(newer, from: session, writes: true)
    // The older one is called off on its own stream.
    var told: FileMessage?
    while let message = try await slow.next() {
      told = message
    }
    #expect(told == .failed(.cancelled))
    await slow.end()
    let end = try await Self.send(newer, picture: Self.second, on: try #require(await streams.next()))
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(fake.copied.all.map(\.files) == [.picture(Self.second)])
    #expect(fake.copied.last?.since == 5)
    // The newer one's answer reaches the Mac before its end is shown here.
    await reports.until { Self.ended(reports) != nil }
    // The older one's end is never shown, only the newer one's.
    let ends = reports.all.compactMap { report -> FileEnd? in
      guard case .ended(let end) = report?.stage else {
        return nil
      }
      return end
    }
    #expect(ends == [.landed(FileLanding(outcome: .onClipboard, name: "Picture.png"))])
  }

  @Test("a picture stopped by files that wait for Bring, whose ask text copied after took away, leaves no card behind")
  func stoppedPictureLeavesNoCard() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    fetches.letGo(since: 5)
    fetches.offer(try Self.picture(1, Self.first), from: session, writes: true)
    let slow = try #require(await streams.next())
    _ = try await slow.next()
    try await slow.send(
      .offer(try #require(FileOffer(purpose: .pastedPicture, items: 1, bytes: 9, name: "Picture.png")))
    )
    #expect(try await slow.next() == .accept)
    let files = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
    fetches.offer(files, from: session, writes: true, holding: 5)
    while try await slow.next() != nil {}
    fetches.textCopied()
    await slow.end()
    await fetches.settled()
    #expect(reports.last == .some(nil))
  }
}
