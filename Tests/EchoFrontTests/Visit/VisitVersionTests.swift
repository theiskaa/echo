import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

/// A visit to a Mac whose Echo is of version 4, played in that version's own bytes: the visit ends saying that Mac's
/// Echo is older, with the way on, never as a link that failed.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct VisitVersionTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  @Test(
    "a visit to a Mac of version 4 ends saying Echo there is older, from either front end",
    arguments: [Here.mac, .iPad]
  )
  func olderMac(here: Here) async throws {
    let (link, send, received, close) = Link.facingVersionFour(local: homeKey, peer: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.facts.here = here
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    #expect(try VersionFour.read(try await received()) == .otherVersion(WireVersion.current))
    try send(VersionFour.welcome(name: "Studio", paired: true))
    await eventually { visit.shown?.chrome.status == ViewerWords.otherVersionState }
    #expect(visit.shown?.chrome.message?.title == ViewerWords.olderThere("Studio"))
  }

  @Test(
    "a visit's hello says what this device is",
    arguments: [(Here.mac, ViewerKind.mac), (.iPad, .iPad), (.iPhone, .iPhone)]
  )
  func helloSaysDevice(here: Here, device: ViewerKind) async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.facts.here = here
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    guard case .hello(let hello) = try await mac.control.receive() else {
      Issue.record("no hello")
      return
    }
    #expect(hello.device == device)
    visit.disconnect()
  }
}
