import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a phone does with files the Mac offers as they are copied there while the phone holds it, through a whole
/// visit to a Mac played on the other end of a link in memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitAsMadeTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  private static func report() throws -> FilesOffered {
    try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: 400, name: "report.pdf"))
  }

  // A visit on a phone that took control of Studio and holds it, a key sent, with Studio's end of the link.
  private func holding() async throws -> (Visit, Link, @Sendable () -> Void) {
    let (visit, mac, close, _) = try await held()
    return (visit, mac, close)
  }

  // As ``holding()``, with the front the visit writes the clipboard through.
  private func held() async throws -> (Visit, Link, @Sendable () -> Void, RecordedFront) {
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.arrives = true
    front.alone = .picture
    front.facts.here = .iPhone
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.input?.hold(true)
    visit.input?.input(.key(key))
    return (visit, mac, close, front)
  }

  @Test(
    "files the Mac offers as a phone holds it show their card at once, and Bring What … Copied fetches them, no let go",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringWhileHolding() async throws {
    let (visit, mac, close) = try await holding()
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let heard = visit.copiesHeard
    try await mac.control.send(.filesOffered(try Self.report()))
    await eventually { visit.files?.shown.fetch?.stage == .asking }
    visit.bringCopied(heardSince: heard)
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    #expect(visit.shown?.chrome.note == nil)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "a picture the Mac offers as a phone holds it asks first, its card shown at once, and comes only with Bring",
    .enabled(if: Frame.pictureDecodes)
  )
  func pictureAsksFirst() async throws {
    let (visit, mac, close) = try await holding()
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await mac.control.send(.filesOffered(offered))
    await eventually { visit.files?.shown.fetch?.stage == .asking }
    #expect(visit.shown?.chrome.transfer?.line == ViewerWords.bringWhatCopied("Studio"))
    #expect(visit.shown?.chrome.transfer?.cancel == ViewerWords.notNow)
    visit.send(.bringFiles)
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "one picture file the Mac offers just after a phone let go of it comes by itself, as after any let go",
    .enabled(if: Frame.pictureDecodes)
  )
  func pictureFileAfterLetGo() async throws {
    let (visit, mac, close) = try await holding()
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    visit.input?.hold(false)
    let offered = try #require(
      FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: 400, name: "Screenshot.png")
    )
    try await mac.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "leaving as a phone asks to bring what the Mac copied waits for Bring or Not Now, and a second leave goes at once",
    .enabled(if: Frame.pictureDecodes),
    arguments: [ViewerEvent.bringFiles, .cancelTransfer, .leave]
  )
  func leaveAsksFirst(_ answer: ViewerEvent) async throws {
    let (visit, mac, close) = try await holding()
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    try await mac.control.send(.filesOffered(try SideStream<FileMessage>.offered(1, picture: .png)))
    await untilObserved { visit.shown?.chrome.transfer?.mark == .offered }
    visit.send(.leave)
    #expect(visit.visiting == "Studio.local")
    visit.send(answer)
    #expect(visit.visiting == nil)
    guard answer == .bringFiles else {
      return
    }
    let stream = try #require(await streams.next())
    guard case .fetch(let fetch) = try await stream.next() else {
      Issue.record("the Mac was asked for nothing")
      return
    }
    #expect(fetch.id == 1)
    await stream.end()
  }

  @Test(
    "a picture still coming as a phone leaves the visit lands on its clipboard once it comes",
    .enabled(if: Frame.pictureDecodes)
  )
  func pictureLandsAfterPause() async throws {
    let (visit, mac, close, front) = try await held()
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    // A picture copied just as the phone let go comes by itself, as it does once the person leaves for another app.
    visit.input?.hold(false)
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await mac.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    #expect(visit.pause() != nil)
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(front.clipboard.placed.count == 1)
  }
}
