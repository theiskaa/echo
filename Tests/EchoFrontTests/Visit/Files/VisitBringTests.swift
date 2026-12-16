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
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  @Test(
    "asking for what the Mac copied lets go of it, and files it offers then come at once, over what comes by itself",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringCopiedFetchesAtOnce() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.bringCopied()
    let big = try #require(
      FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "movie.mov")
    )
    try await mac.control.send(.filesOffered(big))
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    #expect(visit.shown?.chrome.transfer?.action == nil)
    await stream.end()
    visit.disconnect()
  }
}
