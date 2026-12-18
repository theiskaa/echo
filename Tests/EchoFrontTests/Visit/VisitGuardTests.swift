import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// When opening, pausing, resuming and leaving a visit do something, and which visit each one counts as.
@MainActor
struct VisitGuardTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  @Test("opening the Mac under way, at its address or wherever else a look found it, only brings it forward")
  func sameMacComesForward() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    let opened = front.calls.count
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    visit.connect(to: "100.64.0.7", called: "Studio", expecting: studioKey)
    #expect(Array(front.calls[opened...]) == [.present, .present])
    #expect(visit.shown?.serial == 1)
  }

  @Test("opening the Mac whose visit ended opens it anew, as the next visit")
  func endedGivesWay() async throws {
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let front = try await RecordedFront.home(dials: [unreachable, unreachable])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.shown?.ended == true }
    let ended = front.calls.count
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    #expect(visit.shown?.serial == 2)
    #expect(visit.shown?.ended == false)
    #expect(Array(front.calls[ended...].prefix(6)) == [.endDrag, .end, .changed, .present, .renderer, .begin])
  }

  @Test("a visit opened again after it ended keeps its number")
  func againKeepsNumber() async throws {
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let front = try await RecordedFront.home(dials: [unreachable, unreachable])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.shown?.ended == true }
    visit.send(.again)
    #expect(visit.shown?.ended == false)
    #expect(visit.shown?.serial == 1)
  }

  @Test("a paused visit goes on under the next number")
  func pausedTakesNextNumber() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (_, visit) = try await studioOpen(mac, dials: [.success(link)])
    #expect(visit.shown?.serial == 1)
    let drained = visit.pause()
    #expect(visit.shown?.serial == 2)
    #expect(visit.drainingVisits == 1)
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
    #expect(visit.drainingVisits == 0)
    visit.resume()
    #expect(visit.shown?.serial == 2)
  }

  @Test("a visit whose codes differ, and one paired again, each go on under the next number")
  func differAndPairAgainTakeNextNumber() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let differing = try await RecordedFront.home(dials: [.success(link)])
    let differs = Visit(front: differing.front, clock: clock)
    differs.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try await mac.pairByHand()
    await eventually { differs.shown?.chrome.message?.action?.event == .codesMatch }
    #expect(differs.shown?.serial == 1)
    differs.send(.codesDiffer)
    #expect(differs.shown?.serial == 2)
    let otherKey = Result<Link, LinkError>.failure(.otherKey("Studio"))
    let pairing = try await RecordedFront.home(paired: [studio], dials: [otherKey, otherKey])
    let pairs = Visit(front: pairing.front, clock: clock)
    pairs.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    await eventually { pairs.shown?.ended == true }
    #expect(pairs.shown?.serial == 1)
    pairs.send(.pairAgain)
    await eventually { pairs.shown?.serial == 2 }
  }

  @Test("Pair Again… is busy until the key is forgotten, and opens nothing anew once Echo began closing meanwhile")
  func pairAgainWhileClosing() async throws {
    let otherKey = Result<Link, LinkError>.failure(.otherKey("Studio"))
    let front = try await RecordedFront.home(paired: [studio], dials: [otherKey, otherKey])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    await eventually { visit.shown?.ended == true }
    let ended = front.calls.count
    visit.send(.pairAgain)
    #expect(visit.pairingAgain == 1)
    visit.isClosing = true
    await eventually { visit.pairingAgain == 0 }
    #expect(visit.shown?.serial == 1)
    #expect(visit.shown?.ended == true)
    #expect(!front.calls[ended...].contains(.begin))
  }

  @Test("while Echo closes, no visit opens, none carries on, and its controls do nothing")
  func closingDoesNothing() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let unopened = try await RecordedFront.home(paired: [studio], dials: [])
    let never = Visit(front: unopened.front, clock: clock)
    never.isClosing = true
    never.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    #expect(unopened.calls.isEmpty)
    #expect(never.shown == nil)
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    let drained = visit.pause()
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
    visit.isClosing = true
    let paused = front.calls.count
    visit.resume()
    visit.send(.toggleStats)
    visit.send(.leave)
    #expect(front.calls.count == paused)
    #expect(visit.shown?.chrome.showsStats == false)
    #expect(visit.shown != nil)
  }

  @Test("only a paused visit is resumed, and only one still trying is paused")
  func resumeAndPauseGuards() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    let running = front.calls.count
    visit.resume()
    #expect(front.calls.count == running)
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let endedFront = try await RecordedFront.home(dials: [unreachable])
    let ended = Visit(front: endedFront.front, clock: clock)
    #expect(ended.pause() == nil)
    ended.resume()
    #expect(endedFront.calls.isEmpty)
    ended.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { ended.shown?.ended == true }
    let over = endedFront.calls.count
    #expect(ended.pause() == nil)
    ended.resume()
    #expect(endedFront.calls.count == over)
    #expect(ended.shown?.ended == true)
  }

  @Test("leaving a visit that already ended waits for nothing", .timeLimit(.minutes(1)))
  func leaveEnded() async throws {
    let front = try await RecordedFront.home(dials: [.failure(.unreachable("Studio"))])
    let visit = Visit(front: front.front, clock: clock)
    await visit.leave()
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.shown?.ended == true }
    await visit.leave()
    #expect(visit.shown == nil)
    #expect(front.calls.suffix(3) == [.endDrag, .end, .changed])
  }

  // A visit to Studio, a paired Mac, which `mac` let in on the first of `dials`.
  private func studioOpen(_ mac: Link, dials: [Result<Link, LinkError>]) async throws -> (RecordedFront, Visit) {
    let front = try await RecordedFront.home(paired: [studio], dials: dials)
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    return (front, visit)
  }
}
