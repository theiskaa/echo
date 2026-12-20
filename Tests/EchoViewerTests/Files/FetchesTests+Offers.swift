import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Fetches of what the other Mac offered, against a shared Mac played by hand on the other end of a link in memory.
extension FetchesTests {
  @Test("over the limit it waits for Bring, and a sender that stops holds it only until the person cancels")
  func bringAndCancel() async throws {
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
    let big = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a"))
    fetches.letGo(since: 0)
    fetches.offer(big, from: session, writes: true)
    #expect(reports.last??.stage == .asking)
    fetches.bring(since: 0)
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    try await stream.send(
      .offer(try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a")))
    )
    #expect(try await stream.next() == .accept)
    // The sender says nothing more; the person cancels.
    fetches.cancel()
    var told: FileMessage?
    while let message = try await stream.next() {
      told = message
    }
    #expect(told == .failed(.cancelled))
    // Told, the sender ends its side, which lets the cancel finish.
    await stream.end()
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
    #expect(fake.tree.events.last == "discard /in")
    // The fetch after it goes.
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let next = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(next == .landed(FileLanding(outcome: .onClipboard, name: "report.pdf")))
  }

  @Test("an offer from a session that ended is never fetched, on the next session's link or any")
  func earlierSession() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let first = fetches.begin()
    do {
      // Cancelled and waited for as this block ends, however it ends.
      async let _: Void = fetches.serve(viewer, as: first)
      fetches.letGo(since: 0)
    }
    let second = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: second)
    defer { close() }
    let old = try #require(FilesOffered(id: 9, purpose: .pastedFiles, items: 1, bytes: 4, name: "report.pdf"))
    fetches.offer(old, from: first, writes: true)
    fetches.letGo(since: 0)
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.offer(offered, from: second, writes: true)
    // The first stream opened is the second session's fetch, of its own number.
    let stream = try #require(await streams.next())
    #expect(try await Self.send(offered, on: stream) == .landed(FileLanding(outcome: .onClipboard, name: "report.pdf")))
  }

  @Test("an offer to ask about while a fetch is under way is left, so its card never takes the fetch's place")
  func askDuringFetch() async throws {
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
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    let big = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a"))
    fetches.letGo(since: 0)
    fetches.offer(big, from: session, writes: true)
    #expect(!reports.all.contains { $0?.stage == .asking })
    await stream.end()
  }

  @Test("an offer waiting for Bring that the person puts away leaves no card, and Bring then fetches nothing")
  func putAway() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    let session = fetches.begin()
    let big = try #require(FilesOffered(id: 2, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "a"))
    fetches.letGo(since: 0)
    fetches.offer(big, from: session, writes: true)
    #expect(reports.last??.stage == .asking)
    fetches.cancel()
    #expect(reports.all.count == 2)
    #expect(reports.last == .some(nil))
    fetches.bring(since: 0)
    await fetches.settled()
  }

  @Test("a picture larger than one is held is said to be too big, and a second offer after one let go is left")
  func tooBig() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    let session = fetches.begin()
    let huge = try #require(
      FilesOffered(id: 3, purpose: .pastedPicture, items: 1, bytes: HeldPicture.longest + 1, name: "Picture.png")
    )
    fetches.letGo(since: 0)
    fetches.offer(huge, from: session, writes: true)
    #expect(reports.last??.stage == .tooBig)
    fetches.offer(try Self.offered(["/d/report.pdf"]), from: session, writes: true)
    #expect(reports.all.count == 1)
    await fetches.settled()
  }

  @Test("a copy made as the phone holds the Mac, dropping the only fetch waiting, lets those waiting to settle go on")
  @MainActor
  func droppedWaitingSettles() async throws {
    let fake = FakeBringing(alone: .picture)
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    let session = fetches.begin()
    fetches.letGo(since: 0)
    let picture = try #require(FilesOffered(id: 1, purpose: .pastedPicture, items: 1, bytes: 9, name: "Picture.png"))
    fetches.offer(picture, from: session, writes: true)
    // Unstructured: waits to settle from before the newer copy comes, as a visit left does.
    let settling = Task { @MainActor in await fetches.settled() }
    // The main actor runs the wait as far as it begins waiting before going on here.
    await Task.yield()
    fetches.offer(try Self.offered(["/d/report.pdf"]), from: session, writes: true, holding: 0)
    await withTaskCancellationHandler {
      await settling.value
    } onCancel: {
      settling.cancel()
    }
  }
}
