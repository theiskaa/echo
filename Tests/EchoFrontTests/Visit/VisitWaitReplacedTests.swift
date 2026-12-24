import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// A wait of a visit's whose time ran out just as another took its place: it does nothing to what replaced it.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitWaitReplacedTests {
  private static let short = Duration.milliseconds(100)
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()

  @Test(
    "a note said just as the one before it ran out stays for its own few seconds",
    .enabled(if: Frame.pictureDecodes)
  )
  func noteSaidAsOneRanOut() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (visit, studioMac) = try await studioShown(by: mac, over: link)
    visit.say("First")
    await clock.untilSession(asleepBeside: Visit.passingNote)
    await clock.pass(Visit.passingNote - Self.short, answeredBy: studioMac)
    // The first note's time runs out, and the second is said before the wait that ran out takes its turn.
    clock.advance(by: Self.short)
    visit.say("Second")
    await clock.untilSession(asleepBeside: Visit.passingNote)
    await clock.pass(Visit.passingNote - Self.short, answeredBy: studioMac)
    #expect(visit.shown?.chrome.note == "Second")
    await clock.pass(Self.short, answeredBy: studioMac)
    await untilObserved { visit.shown?.chrome.note == nil }
    visit.disconnect()
  }

  @Test(
    "how files ended, said just as the card before it ran out, stays for its own few seconds",
    .enabled(if: Frame.pictureDecodes)
  )
  func endSaidAsOneRanOut() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let (visit, studioMac) = try await studioShown(by: mac, over: link)
    visit.keyChanged(true)
    let files = try #require(visit.files)
    files.refuse(.notControlled, name: "First.txt", count: 1)
    await clock.untilSession(asleepBeside: Visit.passingNote)
    await clock.pass(Visit.passingNote - Self.short, answeredBy: studioMac)
    // The first card's time runs out, and the next end is said before the wait that ran out takes its turn.
    clock.advance(by: Self.short)
    files.refuse(.displayChanged, name: "Second.txt", count: 1)
    let second = try #require(visit.shown?.chrome.transfer)
    await clock.untilSession(asleepBeside: Visit.passingNote)
    await clock.pass(Visit.passingNote - Self.short, answeredBy: studioMac)
    #expect(visit.shown?.chrome.transfer == second)
    await clock.pass(Self.short, answeredBy: studioMac)
    await untilObserved { visit.shown?.chrome.transfer == nil }
    visit.disconnect()
  }

  @Test("a Mac opened just as connecting to the one before had lasted says what to check only once its own wait has")
  func waitLastedAsAnotherOpens() async throws {
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dial: RecordedFront.unanswered)
    let visit = front.openStudio(on: clock)
    await clock.until(asleep: Visit.connectingDelay, VisitWait.stillConnecting)
    clock.advance(by: Visit.connectingDelay)
    await untilObserved { visit.shown?.chrome.message?.title == ViewerWords.connecting("Studio") }
    let lasted = visit.waitLasts
    // Connecting to Studio has lasted, and Den is opened before the wait that ran out takes its turn.
    clock.advance(by: VisitWait.stillConnecting - Visit.connectingDelay)
    visit.connect(to: "Den.local", called: "Den", expecting: nil)
    await lasted?.value
    await clock.until(asleep: Visit.connectingDelay, VisitWait.stillConnecting)
    clock.advance(by: Visit.connectingDelay)
    await untilObserved { visit.shown?.chrome.message != nil }
    #expect(visit.shown?.chrome.message?.title == ViewerWords.connecting("Den"))
    visit.disconnect()
  }

  @Test(
    "a visit carried on just as Reconnecting was to show over its picture shows it only once its own wait has lasted"
  )
  func chipDueAsTheVisitCarriesOn() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    let front = try await RecordedFront.pairedOnce(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.welcome()
    await untilObserved { visit.shown?.letIn == true }
    close()
    await untilObserved { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    await clock.until(asleep: VisitWait.reconnectingChip)
    let lasted = visit.waitLasts
    // The chip's moment comes, and the visit is paused and carried on before the wait that ran out takes its turn.
    clock.advance(by: VisitWait.reconnectingChip)
    visit.pause()
    visit.resume()
    await lasted?.value
    #expect(visit.shown?.chrome.reconnecting == nil)
    visit.disconnect()
  }

  // A visit to Studio whose picture has drawn, on `link`, with `mac` answering for Studio and the moment before
  // Connecting would have shown passed, so only the session waits on the clock.
  private func studioShown(by mac: Link, over link: Link) async throws -> (Visit, AnsweringMac) {
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    let studioMac = AnsweringMac(mac)
    try await studioMac.showPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    await clock.untilSession(asleepBeside: Visit.connectingDelay)
    clock.advance(by: Visit.connectingDelay)
    return (visit, studioMac)
  }
}
