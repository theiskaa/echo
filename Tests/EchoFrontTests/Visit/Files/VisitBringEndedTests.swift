import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a Bring What … Copied still waiting for its answer leaves once its visit ended.
@Suite(.timeLimit(.minutes(1)), .enabled(if: Frame.pictureDecodes))
@MainActor
struct VisitBringEndedTests {
  private let clock = ManualClock()

  @Test("a Bring What … Copied asked as the visit ended says nothing on the visit opened again, however long it waits")
  func bringSaysNothingAfterTryAgain() async throws {
    let (first, firstMac, closeFirst) = RecordedFront.studioPair()
    let (second, secondMac, closeSecond) = RecordedFront.studioPair()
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
    await visit.bringWaits.waiting?.value
    #expect(visit.shown?.chrome.note == nil)
  }

  @Test("a Bring What … Copied whose wait ran out just as its visit ended says nothing after the end")
  func bringOutOfTimeAsTheVisitEnds() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let visit = try await bringAsked(on: mac, dials: [.success(link)])
    let waits = visit.bringWaits.waiting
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
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dials: dials)
    front.arrives = true
    let visit = front.openStudio(on: clock)
    try await AnsweringMac(mac)
      .showPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    await clock.untilSession(asleepBeside: Visit.connectingDelay)
    clock.advance(by: Visit.connectingDelay)
    await visit.connectingLasts.waiting?.value
    visit.send(.control)
    visit.bringCopied(heardSince: visit.copiesHeard)
    #expect(visit.shown?.chrome.note == PaletteWords.asking("Studio"))
    await clock.untilSession(asleepBeside: NothingNewRule.wait)
    return visit
  }
}
