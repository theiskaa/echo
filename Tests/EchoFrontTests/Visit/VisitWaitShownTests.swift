import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a visit says only once a wait has lasted, and what it shows only for a moment.
@MainActor
struct VisitWaitShownTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()

  @Test("Connecting shows only once a dial has taken a moment, and what to check once it has taken long")
  func connectingLasts() async throws {
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dial: RecordedFront.unanswered)
    let visit = front.openStudio(on: clock)
    #expect(visit.shown?.chrome.message == nil)
    await eventually { clock.sleeping == 2 }
    clock.advance(by: Visit.connectingDelay)
    await eventually { visit.shown?.chrome.message?.title == ViewerWords.connecting("Studio") }
    await eventually { clock.sleeping == 1 }
    clock.advance(by: VisitWait.stillConnecting - Visit.connectingDelay)
    await eventually { visit.shown?.chrome.message?.title == ViewerWords.stillConnecting("Studio") }
    #expect(clock.sleeping == 0)
    visit.disconnect()
  }

  @Test("Connecting shows at once where the front end asks for it, with no wait")
  func connectingAtOnce() async throws {
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dial: RecordedFront.unanswered)
    let visit = front.openStudio(on: clock)
    visit.showConnecting()
    #expect(visit.shown?.chrome.message?.title == ViewerWords.connecting("Studio"))
    visit.disconnect()
  }

  @Test("Reconnecting shows over a paused picture only once the pause has lasted, and what to check later still")
  func reconnectingLasts() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    let front = try await RecordedFront.pairedOnce(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    close()
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    #expect(visit.shown?.chrome.reconnecting == nil)
    #expect(visit.connection == Connection.idle)
    // The moment before Connecting would have shown, and the wait over the paused picture: the first dial again is
    // at once.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: VisitWait.reconnectingChip)
    await eventually { visit.shown?.chrome.reconnecting == ViewerWords.reconnecting }
    #expect(visit.shown?.chrome.reconnectingDetail == ViewerWords.reconnectingDetail)
    #expect(visit.connection == Connection.opening("Studio.local"))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: VisitWait.stillReconnecting - VisitWait.reconnectingChip)
    await eventually { visit.shown?.chrome.reconnectingDetail == ViewerWords.stillTrying("Studio") }
    visit.disconnect()
  }

  @Test("a note of an action the Mac couldn't carry out goes after a few seconds", .enabled(if: Frame.pictureDecodes))
  func notePasses() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    let studioMac = AnsweringMac(mac)
    try await studioMac.showPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    // The moment before Connecting would have shown passes first, so only the session waits after.
    await eventually { clock.sleeping == ManualClock.sessionWaits + 1 }
    clock.advance(by: Visit.connectingDelay)
    try await mac.control.send(.actionOff(ActionOff(.notificationCenter)))
    let note = try #require(ViewerWords.actionOff(.notificationCenter, on: "Studio"))
    await eventually { visit.shown?.chrome.note == note }
    await eventually { clock.sleeping == ManualClock.sessionWaits + 1 }
    // The note's few seconds pass while the Mac goes on answering, so the picture stays live under it.
    let short = Duration.milliseconds(100)
    await clock.pass(Visit.passingNote - short, answeredBy: studioMac)
    #expect(visit.shown?.chrome.note == note)
    await clock.pass(short, answeredBy: studioMac)
    await eventually { visit.shown?.chrome.note == nil }
    #expect(visit.shown?.chrome.dimmed == false)
    visit.disconnect()
  }
}
