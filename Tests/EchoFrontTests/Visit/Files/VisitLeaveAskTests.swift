import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// How a leave on a phone waits for the card asking to bring what the Mac copied, and goes once nothing asks any more,
/// through a whole visit to a Mac played on the other end of a link in memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitLeaveAskTests {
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
    "opening another Mac as a phone asks to bring what the Mac copied first, then opens it with either answer",
    .enabled(if: Frame.pictureDecodes),
    arguments: [ViewerEvent.bringFiles, .cancelTransfer]
  )
  func switchAsksFirst(_ answer: ViewerEvent) async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, _, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let visit = try await asking(by: studioMac, dials: [.success(first), .success(second)])
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    #expect(visit.visiting == "Studio.local")
    visit.send(answer)
    #expect(visit.visiting == "Work.local")
  }

  @Test(
    "a leave waiting for the ask goes once text copied on the Mac takes the place of what it asked about",
    .enabled(if: Frame.pictureDecodes)
  )
  func leaveGoesAsTheAskGoes() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await asking(by: mac, dials: [.success(link)])
    visit.send(.leave)
    #expect(visit.visiting == "Studio.local")
    try await mac.control.send(.clipboard(try #require(ClipboardText("made there"))))
    await untilObserved { visit.shown?.chrome.transfer == nil }
    #expect(visit.visiting == nil)
  }

  @Test(
    "a leave waiting for the ask goes as the visit ends by itself, so nothing is left to leave on a later answer",
    .enabled(if: Frame.pictureDecodes)
  )
  func leaveGoesAsTheVisitEnds() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await asking(by: mac, dials: [.success(link)])
    visit.send(.leave)
    try await mac.control.send(.notice(.ended))
    await untilObserved { visit.shown?.ended != false }
    #expect(visit.shown == nil)
  }
}
