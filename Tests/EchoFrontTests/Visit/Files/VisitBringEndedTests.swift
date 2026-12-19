import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a Bring What … Copied still waiting for its answer leaves once its visit ended.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitBringEndedTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  @Test(
    "a Bring What … Copied asked as the visit ended says nothing on the visit opened again, however long it waits",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringSaysNothingAfterTryAgain() async throws {
    let (first, firstMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, secondMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { closeSecond() }
    let visit = try await bringAsked(on: firstMac, dials: [.success(first), .success(second)])
    try await firstMac.control.send(.notice(.ended))
    closeFirst()
    await untilObserved { visit.shown?.ended == true }
    visit.send(.again)
    let reopened = AnsweringMac(secondMac)
    try await reopened.showPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    await clock.pass(NothingNewRule.wait, answeredBy: reopened)
    // A bring still waiting would have said its line by the time it ends.
    await visit.bringWaits?.value
    #expect(visit.shown?.chrome.note == nil)
  }

  @Test(
    "a Bring What … Copied whose wait ran out just as its visit ended says nothing after the end",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringOutOfTimeAsTheVisitEnds() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let visit = try await bringAsked(on: mac, dials: [.success(link)])
    let waits = visit.bringWaits
    clock.advance(by: NothingNewRule.wait)
    // The visit ends by itself before the wait that just ran out takes its turn.
    visit.end(.stopped)
    await waits?.value
    #expect(visit.state.passingNote == nil)
    visit.disconnect()
  }

  // A visit to Studio, its picture live and controlled, the moment before Connecting would show passed, and a Bring
  // What … Copied asked, whose wait for an answer the Mac on `mac` never gives has begun.
  private func bringAsked(on mac: Link, dials: [Result<Link, LinkError>]) async throws -> Visit {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: dials)
    front.arrives = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await AnsweringMac(mac)
      .showPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    await clock.untilSession(asleepBeside: Visit.connectingDelay)
    clock.advance(by: Visit.connectingDelay)
    await visit.connectingLasts?.value
    visit.send(.control)
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    await clock.untilSession(asleepBeside: NothingNewRule.wait)
    return visit
  }
}
