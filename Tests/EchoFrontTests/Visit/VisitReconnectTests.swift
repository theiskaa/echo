import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoLink

/// A visit that connects again after its link went: where it dials the Mac, and when it asks for the picture.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitReconnectTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let first = DisplayInfo.retina(id: 1, name: "", width: 32, height: 32)
  private let second = DisplayInfo.retina(id: 2, name: "", width: 32, height: 32)

  @Test(
    "a Mac whose link drops is dialled first where it was reached, and after a pause where it was asked",
    arguments: [false, true]
  )
  func dialsWhereReached(paused: Bool) async throws {
    let (link, mac, drop) = RecordedFront.studioPair()
    defer { drop() }
    let links = Mutex([link])
    let dialled = Told<String>()
    let studio = RecordedFront.studio.key
    let (identity, store) = try await RecordedFront.identityAndStore(paired: [RecordedFront.studio])
    try await store.keepRoutes(
      [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))],
      for: RecordedFront.studio.key
    )
    // Away from its network, the Mac answers only at its route.
    let front = RecordedFront(identity: identity, store: store) { address, name, _, key, _ throws(LinkError) in
      #expect(key == studio)
      dialled.record(address)
      guard address == "100.101.102.103", let link = links.withLock({ $0.popLast() }) else {
        throw .unreachable(name)
      }
      return link
    }
    let visit = front.openStudio(on: clock)
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    try await mac.welcome()
    await eventually { visit.state.isLetIn }
    if paused {
      let drained = visit.pause()
      await clock.passLastCopy(beside: ManualClock.sessionWaits)
      await drained?.value
      visit.resume()
    } else {
      drop()
    }
    await dialled.until { dialled.all.count == 3 }
    #expect(dialled.all == ["Studio.local", "100.101.102.103", paused ? "Studio.local" : "100.101.102.103"])
    visit.disconnect()
  }

  @Test("a reconnect asks for the picture once, as it is let in and before the Mac lists its displays")
  func asksBeforeDisplays() async throws {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let (front, visit) = try await paused(over: [link, again], mac: mac)
    let resumed = front.calls.count
    visit.resume()
    try await macAgain.welcome()
    await eventually { front.calls[resumed...].contains(.display(first.id)) }
    visit.resize(Viewport(display: first.id, width: 64, height: 64))
    #expect(try await viewport(at: macAgain).display == first.id)
    try await macAgain.control.send(.displays(Displays(firstOf: [first, second])))
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 1, display: first.id, width: 64, height: 64, answers: 1))
    )
    try await macAgain.video.send(.picture())
    await eventually { visit.state.placesInput }
    let asked = front.calls[resumed...].filter { [.newSession, .display(first.id)].contains($0) }
    #expect(asked == [.newSession, .display(first.id)])
  }

  @Test("a picture that draws before the Mac lists its displays takes the paused one's place at once, control with it")
  func drawnBeforeListed() async throws {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let (front, visit) = try await paused(over: [link, again], mac: mac, in: .controlling)
    let resumed = front.calls.count
    visit.resume()
    try await macAgain.welcome()
    await eventually { front.calls[resumed...].contains(.display(first.id)) }
    visit.resize(Viewport(display: first.id, width: 64, height: 64))
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 1, display: first.id, width: 64, height: 64, answers: 1))
    )
    try await macAgain.video.send(.picture())
    await eventually { visit.state.watched?.drawnGeneration == 1 && visit.state.paused == nil }
    #expect(visit.shown?.chrome.hasPicture == true)
    #expect(visit.shown?.chrome.mode == .controlling)
    #expect(visit.state.placesInput)
    // An on-screen keyboard stays up only where nothing in between says the person watches.
    #expect(!said(MacWords.connecting, by: front, since: resumed))
  }

  @Test(
    "a picture that fails as the Mac says it has no display on leaves the paused one, and is asked for once it has one",
    arguments: [false, true]
  )
  func failedWhileAsleep(listedFirst: Bool) async throws {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let (front, visit) = try await paused(over: [link, again], mac: mac)
    let resumed = front.calls.count
    let studioMac = try await askedAgain(visit, front, by: macAgain)
    let none = ControlMessage.displays(Displays(firstOf: []))
    for message in listedFirst ? [none, .notice(.pictureFailed)] : [.notice(.pictureFailed), none] {
      try await macAgain.control.send(message)
    }
    await studioMac.answer()
    await clock.until(asleep: ViewerSession.retryLasts)
    await clock.pass(ViewerSession.retryLasts, answeredBy: studioMac)
    // The device is turned meanwhile, which the Mac can't show either, and the window gives up waiting.
    visit.resize(Viewport(display: first.id, width: 32, height: 64))
    await eventually { studioMac.viewports.count == 2 }
    try await macAgain.control.send(.notice(.pictureFailed))
    visit.pictureNeverDrew()
    await studioMac.answer()
    #expect(visit.shown?.chrome.status == ViewerWords.reconnecting)
    #expect(visit.shown?.chrome.hasPicture == true)
    try await macAgain.control.send(.displays(Displays(firstOf: [first])))
    await eventually { studioMac.viewports.count == 3 }
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 1, display: first.id, width: 32, height: 64, answers: 2))
    )
    try await macAgain.video.send(.picture())
    await eventually { visit.state.placesInput }
    #expect(!said(ViewerWords.noPictureState, by: front, since: resumed))
  }

  @Test(
    "a Mac that can't give its picture or list its displays says so, with Try Again: at once once both failed, or in time",
    arguments: [
      [],
      [.notice(.pictureFailed)],
      [.displays(Displays(firstOf: [])), .notice(.pictureFailed)],
    ] as [[ControlMessage]]
  )
  func failedForGood(then: [ControlMessage]) async throws {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let (front, visit) = try await paused(over: [link, again], mac: mac)
    let studioMac = try await askedAgain(visit, front, by: macAgain)
    try await macAgain.control.send(.notice(.pictureFailed))
    await studioMac.answer()
    await clock.until(asleep: ViewerSession.retryLasts)
    #expect(visit.shown?.chrome.status == ViewerWords.reconnecting)
    for message in then {
      try await macAgain.control.send(message)
    }
    if then.isEmpty {
      await clock.pass(ViewerSession.retryLasts, answeredBy: studioMac)
    }
    await eventually { visit.shown?.chrome.message?.action?.event == .retryPicture }
  }

  @Test("a picture that draws after the Mac said it has no display waits behind the paused one until the Mac lists one")
  func drawnWhileNoneListed() {
    var state = VisitState.open(to: .sample())
    var watching = Watching(name: "work")
    watching.describe(Displays(firstOf: [first]))
    watching.pictureShown = true
    _ = state.heard(.connected(watching))
    state.choose(.controlling)
    state.retry(from: watching)
    state.startSession()
    watching.describe(Displays(firstOf: []))
    _ = state.heard(.connected(watching))
    #expect(state.shownPhase == state.paused.map { .reconnecting($0.picture) })
    watching.describe(Displays(firstOf: [first]))
    _ = state.heard(.connected(watching))
    #expect(state.shownPhase == .connected(watching))
    #expect(state.mode == .controlling)
  }

  @Test("a reconnect goes by the displays as the Mac listed them last, though that session dropped before it drew")
  func goesByLastList() {
    var state = VisitState.open(to: .sample())
    var watching = Watching(name: "work")
    watching.describe(Displays(firstOf: [first, second]))
    watching.pictureShown = true
    _ = state.heard(.connected(watching))
    #expect(state.displaysBefore.isEmpty)
    state.retry(from: watching)
    #expect(state.displaysBefore == [first, second])
    state.startSession()
    // The other display became the Mac's first meanwhile.
    var later = Watching(name: "work")
    later.describe(Displays(firstOf: [second, first]))
    #expect(state.heard(.connected(later))?.ask?.display == second)
    state.retry(from: later)
    #expect(state.displaysBefore == [second, first])
  }

  @Test("a display unplugged meanwhile gives way to the Mac's first, and input waits for the picture asked of that one")
  func displayGoneMeanwhile() async throws {
    let ((link, mac), (again, macAgain), close) = RecordedFront.studioPairs()
    defer { close() }
    let (front, visit) = try await paused(over: [link, again], mac: mac)
    let resumed = front.calls.count
    visit.resume()
    try await macAgain.welcome()
    await eventually { front.calls[resumed...].contains(.display(first.id)) }
    visit.resize(Viewport(display: first.id, width: 64, height: 64))
    try await macAgain.control.send(.displays(Displays(firstOf: [second])))
    await eventually { front.calls[resumed...].contains(.display(second.id)) }
    visit.resize(Viewport(display: second.id, width: 64, height: 64))
    // What the Mac started for the display that is gone is of its first too, at the size the other was shown at.
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 1, display: second.id, width: 64, height: 64, answers: 1))
    )
    try await macAgain.video.send(.picture())
    await eventually { visit.state.watched?.drawnGeneration == 1 }
    #expect(!visit.state.placesInput)
    try await macAgain.control.send(
      .streamStarted(StreamStarted(generation: 2, display: second.id, width: 64, height: 64, answers: 2))
    )
    try await macAgain.video.send(.picture(id: 2, generation: 2))
    await eventually { visit.state.placesInput }
  }

  // A visit to Studio whose first display was shown, paused with its first link closed.
  private func paused(
    over links: [Link],
    mac: Link,
    in mode: ViewerMode = .watching
  ) async throws -> (RecordedFront, Visit) {
    let front = try await RecordedFront.home(paired: [RecordedFront.studio], dials: links.map { .success($0) })
    let visit = front.openStudio(on: clock)
    try await mac.welcome()
    try await mac.control.send(.displays(Displays(firstOf: [first, second])))
    try await mac.control.send(
      .streamStarted(StreamStarted(generation: 1, display: first.id, width: 64, height: 64))
    )
    try await mac.video.send(.picture())
    await eventually { visit.state.placesInput }
    if mode == .controlling {
      visit.send(.control)
    }
    let drained = visit.pause()
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
    return (front, visit)
  }

  // Resumes the visit, and has the Mac let it in and hear the one viewport it asks for before any display is listed.
  private func askedAgain(_ visit: Visit, _ front: RecordedFront, by mac: Link) async throws -> AnsweringMac {
    let paused = front.calls.count
    visit.resume()
    let studioMac = AnsweringMac(mac)
    try await studioMac.letIn()
    await eventually { front.calls[paused...].contains(.display(first.id)) }
    visit.resize(Viewport(display: first.id, width: 64, height: 64))
    await eventually { studioMac.viewports.count == 1 }
    return studioMac
  }

  // Whether chrome drawn since said this of where the visit stood.
  private func said(_ status: String, by front: RecordedFront, since call: Int) -> Bool {
    front.calls[call...].contains { call in
      guard case .draw(let drawn) = call else {
        return false
      }
      return drawn.status == status
    }
  }

  // The next viewport the Mac is told.
  private func viewport(at mac: Link) async throws -> Viewport {
    while true {
      if case .viewport(let viewport) = try await mac.control.receive() {
        return viewport
      }
    }
  }
}
