import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// What a visit makes of the viewer's waits on the visit's own clock: its sessions, its transfers and its fetches.
@MainActor
struct VisitClockTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  @Test("a visit's session waits on its clock, so a Mac gone silent pauses the picture only as that clock moves")
  func sessionOnTheVisitsClock() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    // The moment before Connecting shows and the time it may take, then the session's own waits.
    await clock.untilSession(asleepBeside: Visit.connectingDelay, VisitWait.stillConnecting)
    #expect(visit.shown?.chrome.status == ViewerWords.connectingState)
    // No probe is answered: two seconds of the visit's clock are two of silence, more than a picture stays live for.
    clock.advance(by: .seconds(2))
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    visit.disconnect()
  }

  @Test("Try Again, pressed once or twice, that a Mac with no display never answers shows itself again after a while")
  func retryUnanswered() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    let studioMac = AnsweringMac(mac)
    try await studioMac.letIn()
    try await mac.control.send(.notice(.pictureFailed))
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
    // A second press before the first was drawn is the same ask, and never sets the problem it brings back aside.
    visit.send(.retryPicture)
    visit.send(.retryPicture)
    await eventually { visit.shown?.chrome.message?.action?.event != .retryPicture }
    await clock.pass(ViewerSession.retryLasts, answeredBy: studioMac)
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
    visit.disconnect()
  }

  @Test("Try Again pressed just as the visit ends never asks the window for the picture after it ended")
  func retryThenDisconnect() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await AnsweringMac(mac)
      .letIn()
    try await mac.control.send(.notice(.pictureFailed))
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
    visit.send(.retryPicture)
    visit.disconnect()
    await visit.pictureAsked?.value
    let ended = try #require(front.calls.lastIndex(of: .end))
    #expect(!front.calls[ended...].contains(.askForPicture))
  }

  @Test("Try Again pressed just as the person there stops the visit never asks the window for the picture after it")
  func retryThenStopped() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await AnsweringMac(mac)
      .letIn()
    try await mac.control.send(.notice(.pictureFailed))
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
    visit.send(.retryPicture)
    // The visit ends by itself, its session and serial left as they were, before the ask comes back.
    visit.end(.stopped)
    await visit.pictureAsked?.value
    let ended = try #require(front.calls.lastIndex(of: .end))
    #expect(!front.calls[ended...].contains(.askForPicture))
    visit.disconnect()
  }

  @Test("a picture that never drew here, asked for again, says this device can't show it, with Try Again")
  func pictureNeverDrew() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await AnsweringMac(mac)
      .letIn()
    await eventually { visit.shown?.letIn == true }
    visit.pictureNeverDrew()
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
    visit.disconnect()
  }

  @Test(
    "a visit's transfers wait on its clock, so a paste the Mac never answers ends once that clock passes its limit",
    .enabled(if: Frame.pictureDecodes)
  )
  func transfersOnTheVisitsClock() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let (_, visit, studioMac) = try await studioShown(by: mac, over: link)
    let files = try #require(visit.files)
    files.transfers.paste(picture: Data([1, 2, 3]), named: "Picture.png")
    // The Mac is offered the picture and says nothing; the offer's own limit waits beside the session.
    _ = try #require(await streams.next())
    await clock.until(asleep: FileSending.quietLimit)
    #expect(files.transfer.map { if case .ended = $0.stage { true } else { false } } != true)
    // The limit passes, then the time the other Mac is given to end its side.
    await clock.pass(FileSending.quietLimit + FileGrace.lingering + .seconds(1), answeredBy: studioMac)
    await eventually { files.transfer.map { if case .ended = $0.stage { true } else { false } } == true }
    visit.disconnect()
  }

  @Test(
    "a visit's fetches tell the time since a let go by its clock, so an offer after that clock passed the limit is left",
    .enabled(if: Frame.pictureDecodes)
  )
  func fetchesOnTheVisitsClock() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let (front, visit, studioMac) = try await studioShown(by: mac, over: link)
    visit.send(.control)
    visit.input?.input(.letGo(LetGo()))
    // The Mac answers every probe meanwhile, so the session hears no silence.
    await clock.pass(BringRule.within + .seconds(1), answeredBy: studioMac)
    try await mac.control.send(.filesOffered(try Self.offered(1)))
    // Heard after the offer, in the order it came.
    try await mac.control.send(.pointerShape(.iBeam))
    await eventually { front.shapes == [.iBeam] }
    visit.input?.input(.letGo(LetGo()))
    try await mac.control.send(.filesOffered(try Self.offered(2)))
    // The first fetch the Mac is asked for is the offer made just after a let go.
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("no fetch was asked for")
      return
    }
    #expect(fetch.id == 2)
    visit.disconnect()
  }

  // A visit to Studio whose picture has drawn, on `link`, with `mac` answering for Studio and the moment before
  // Connecting would have shown passed, so only the session waits on the clock. Its picture draws the Mac's pointer,
  // so a pointer's shape tells when what the Mac said before it was heard.
  private func studioShown(by mac: Link, over link: Link) async throws -> (RecordedFront, Visit, AnsweringMac) {
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.drawsPointer = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    let studioMac = AnsweringMac(mac)
    try await studioMac.showPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    await clock.untilSession(asleepBeside: Visit.connectingDelay)
    clock.advance(by: Visit.connectingDelay)
    return (front, visit, studioMac)
  }

  // Files copied on the Mac, small enough to come by themselves.
  private static func offered(_ id: UInt32) throws -> FilesOffered {
    try #require(FilesOffered(id: id, purpose: .pastedFiles, items: 1, bytes: 300, name: "report.pdf"))
  }
}
