import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// How a leave on a phone goes at once while the card asks to bring what the Mac copied, which it puts away, through a
/// whole visit to a Mac played on the other end of a link in memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitLeaveCardTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")
  private let workKey = KeyHash.sample("Work")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  private var work: PairedMac {
    PairedMac(name: "Work", address: "Work.local", key: workKey, mayConnectHere: false)
  }

  // A visit on a phone to Studio that took control of it and holds it, a key sent, with a picture Studio copied
  // waiting for Bring, its card shown.
  private func asking(by mac: Link, dials: [Result<Link, LinkError>]) async throws -> Visit {
    let front = try await RecordedFront.home(paired: [studio, work], dials: dials)
    front.arrives = true
    front.alone = .picture
    front.facts.here = .iPhone
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await ask(in: visit, by: mac)
    return visit
  }

  // The visit, let in by `mac`, takes control and holds it, a key sent, and the picture `mac` copied waits for Bring,
  // its card shown.
  private func ask(in visit: Visit, by mac: Link) async throws {
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    visit.input?.hold(true)
    visit.input?.input(.key(key))
    try await mac.control.send(.filesOffered(try SideStream<FileMessage>.offered(1, picture: .png)))
    await untilObserved { visit.shown?.chrome.transfer?.mark == .offered }
  }

  @Test(
    "leaving as a phone while the card asks to bring what the Mac copied leaves at once and brings nothing",
    .enabled(if: Frame.pictureDecodes)
  )
  func leaveGoesAtOnce() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await asking(by: mac, dials: [.success(link)])
    let fetches = try #require(visit.files?.fetches)
    visit.send(.leave)
    #expect(visit.visiting == nil)
    #expect(!fetches.bring(since: 0))
    // Nothing waits or comes: a fetch would wait here for the Mac, which never answers it.
    await fetches.settled()
  }

  @Test(
    "opening another Mac as a phone while the card asks opens it at once and brings nothing from the Mac left",
    .enabled(if: Frame.pictureDecodes)
  )
  func switchGoesAtOnce() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, _, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let visit = try await asking(by: studioMac, dials: [.success(first), .success(second)])
    let fetches = try #require(visit.files?.fetches)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    #expect(visit.visiting == "Work.local")
    #expect(!fetches.bring(since: 0))
    await fetches.settled()
  }
}
