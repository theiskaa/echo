import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What the person asks for of the Mac's copy, through a whole visit to a Mac played on the other end of a link in
/// memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitBringTests {
  private let clock = ManualClock()

  // Files over what comes by itself.
  private static func big(_ id: UInt32 = 1) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "movie.mov"))
  }

  @Test(
    "asking for what the Mac copied lets go of it, and files it offers then come at once, over what comes by itself"
  )
  func bringCopiedFetchesAtOnce() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (_, visit) = try await RecordedFront.studioForFiles(link, mac: mac, clock: clock)
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.bringCopied()
    try await mac.awaitRelease()
    try await mac.control.send(.filesOffered(try Self.big()))
    let stream = try #require(await streams.next())
    let fetch = try await stream.nextFetch()
    #expect(fetch.id == 1)
    #expect(visit.shown?.chrome.transfer?.action == nil)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "asking for what the Mac copied while watching again after control lets go of nothing: only what is asked for once controlling comes"
  )
  func bringWhileWatching() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (front, visit) = try await RecordedFront.studioForFiles(link, mac: mac, clock: clock)
    await eventually { visit.shown?.chrome.hasPicture == true }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.send(.control)
    visit.send(.watch)
    visit.bringCopied()
    try await mac.control.send(.filesOffered(try Self.big(1)))
    // The visit takes in what its session heard in a turn of its own, in order: the pace told after the offer reaches
    // the front only once the visit took the offer, which is left, as nothing was let go, before the ask below.
    try await mac.control.send(.keyRepeatPace(.off))
    _ = try await mac.saidUntilAnswered()
    await eventually { front.paces.last == .off }
    visit.send(.control)
    visit.bringCopied()
    try await mac.control.send(.filesOffered(try Self.big(2)))
    let stream = try #require(await streams.next())
    let fetch = try await stream.nextFetch()
    #expect(fetch.id == 2)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "a bring the Mac couldn't read what was copied for leaves nothing asked, so files copied there after it wait for Bring",
    arguments: [Notice.clipboardNotAllowed, .filesUnreadable]
  )
  func bringUnreadAsksNothingMore(_ notice: Notice) async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (_, visit) = try await RecordedFront.studioForFiles(link, mac: mac, clock: clock)
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.bringCopied()
    try await mac.awaitRelease()
    try await mac.control.send(.notice(notice))
    try await mac.control.send(.filesOffered(try Self.big()))
    await untilObserved { visit.shown != nil && visit.files?.shown.fetch?.stage == .asking }
    #expect(visit.files?.shown.fetch?.stage == .asking)
    visit.disconnect()
  }

  @Test("why files didn't go shows over files waiting for Bring")
  func refusedOverFilesWaiting() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (_, visit) = try await RecordedFront.studioForFiles(link, mac: mac, clock: clock)
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.bringCopied()
    try await mac.awaitRelease()
    try await mac.control.send(.notice(.filesUnreadable))
    try await mac.control.send(.filesOffered(try Self.big()))
    await untilObserved { visit.shown != nil && visit.files?.shown.fetch?.stage == .asking }
    visit.files?.refuse(.displayChanged, name: "Notes.txt", count: 1)
    #expect(visit.shown?.chrome.transfer?.line == ViewerWords.displayChanged("Notes.txt", count: 1))
    visit.disconnect()
  }
}
