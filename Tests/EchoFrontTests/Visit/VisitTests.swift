import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Observation
import Testing

@testable import EchoFront

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitTests {
  private typealias Drawn = RecordedFront.Drawn

  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")
  private let builtIn = DisplayInfo(
    id: 1,
    name: "Built-in Display",
    pixelWidth: 3456,
    pixelHeight: 2234,
    pointWidth: 1728,
    pointHeight: 1117
  )
  private let studioDisplay = DisplayInfo(
    id: 2,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  @Test("a visit that gets in tells its picture each display, scale, cover, drag and reconnect in turn, and lets it go")
  func orderWhenIn() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (third, macLast, closeThird) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeSecond()
      closeThird()
    }
    let (front, visit) = try await studioOpen(mac, dials: [.success(first), .success(second), .success(third)])
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    visit.show(scale: .actual)
    visit.send(.showDisplay(2))
    visit.show(scale: .fit)
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 2, width: 5120, height: 2880)))
    await eventually { front.calls.filter { $0 == .display(studioDisplay.id) }.count == 2 }
    visit.cover(true)
    visit.cover(false)
    visit.toggleStats()
    let item = try #require(DragItem(.file, named: "report.pdf"))
    try await mac.control.send(.dragOffered(try #require(DragOffered(id: 1, items: [item]))))
    await eventually { front.calls.contains(.dragOut) }
    closeFirst()
    try await macAgain.letIn()
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.filter { $0 == .display(studioDisplay.id) }.count == 3 }
    visit.disconnect()
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await macLast.letIn()
    await eventually { visit.shown?.letIn == true }
    async let left: Void = visit.leave()
    // Once it let go: the leaving's own wait, and both visits left letting their last copy come, each with its
    // session still running.
    await eventually { visit.visiting == nil }
    await clock.passLastCopy(beside: 2 + 2 * ManualClock.sessionWaits)
    await left
    await eventually { visit.drainingVisits == 0 }
    let connecting = Drawn(status: ViewerWords.connectingState, scale: .fit, showsStats: false)
    let reconnecting = Drawn(
      status: ViewerWords.reconnectingState,
      scale: .fit,
      showsStats: true,
      display: studioDisplay.name
    )
    let opening: [RecordedFront.Call] = [.present, .renderer, .begin, .cover(false), .draw(connecting)]
    let shown =
      opening + [
        .changed, .newSession, .display(builtIn.id), .draw(shows(builtIn)),
        .scale(.actual), .draw(shows(builtIn, at: .actual)), .display(studioDisplay.id), .scale(.actual),
        .scale(.fit), .draw(shows(builtIn)),
        .display(studioDisplay.id), .draw(shows(studioDisplay)),
        .cover(true), .cover(false), .draw(shows(studioDisplay, stats: true)),
        .dragOut,
        .draw(reconnecting), .changed, .newSession, .display(studioDisplay.id),
        .endDrag, .end, .changed,
      ]
    #expect(front.calls == shown + opening + [.changed, .endDrag, .end, .changed])
  }

  @Test("another display asks the surface for 100% again only while the front end's own zoom isn't between the stops")
  func displayKeepsZoomBetween() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    visit.zoomed(ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true))
    visit.send(.showDisplay(2))
    await eventually { front.calls.contains(.display(studioDisplay.id)) }
    visit.zoomed(ZoomStanding(scale: .actual, between: false, zoomsIn: true, zoomsOut: true))
    visit.send(.showDisplay(1))
    await eventually { front.calls.filter { $0 == .display(builtIn.id) }.count == 2 }
    #expect(front.calls.filter { $0 == .scale(.actual) }.count == 1)
    #expect(front.calls.last { $0 == .scale(.actual) || $0 == .display(builtIn.id) } == .scale(.actual))
  }

  @Test("a visit that can't get in ends its picture, and begins it again as it is opened again or paired again")
  func orderWhenEnded() async throws {
    let front = try await recordedFront(
      dials: [.failure(.unreachable("Studio")), .failure(.otherKey("Studio")), .failure(.unreachable("Studio"))]
    )
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { front.calls.last == .changed }
    visit.send(.again)
    await eventually { front.calls.filter { $0 == .changed }.count == 2 }
    visit.send(.pairAgain)
    await eventually { front.calls.filter { $0 == .changed }.count == 4 }
    let connecting = Drawn(status: ViewerWords.connectingState, scale: .fit, showsStats: false)
    let cantReach = Drawn(status: ViewerWords.cantReachState, scale: .fit, showsStats: false)
    let otherKey = Drawn(status: ViewerWords.otherKeyState, scale: .fit, showsStats: false)
    let again: [RecordedFront.Call] = [.begin, .cover(false), .draw(connecting)]
    #expect(
      front.calls == [.present, .renderer] + again + [.end, .draw(cantReach), .changed]
        + again + [.end, .draw(otherKey), .changed]
        + [.changed] + again + [.end, .draw(cantReach), .changed]
    )
  }

  @Test("a visit whose codes differ ends its picture at once")
  func orderWhenCodesDiffer() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try await mac.pairByHand()
    await eventually { visit.shown?.chrome.message?.action?.event == .codesMatch }
    visit.send(.codesDiffer)
    let connecting = Drawn(status: ViewerWords.connectingState, scale: .fit, showsStats: false)
    let comparing = Drawn(status: ViewerWords.waitingState, scale: .fit, showsStats: false)
    let differ = Drawn(status: ViewerWords.codesDifferState, scale: .fit, showsStats: false)
    #expect(
      front.calls == [
        .present, .renderer, .begin, .cover(false), .draw(connecting), .draw(comparing), .end, .draw(differ), .changed,
      ]
    )
  }

  @Test("a visit's data adds up its sessions across a reconnect and a pause, with what one giving way still carries")
  func carried() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (third, macLast, closeThird) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeSecond()
      closeThird()
    }
    first.tally.sent(10_000)
    second.tally.sent(20_000)
    third.tally.received(40_000)
    let (_, visit) = try await studioOpen(mac, dials: [.success(first), .success(second), .success(third)])
    #expect(visit.carried == first.tally.carried)
    closeFirst()
    try await macAgain.letIn()
    // Paused once the visit has heard the second session in, so the session drains rather than stopping at once.
    await eventually {
      guard case .connected = visit.state.phase else {
        return false
      }
      return visit.carried == first.tally.carried + second.tally.carried
    }
    await pause(visit)
    second.tally.received(5_000)
    visit.resume()
    try await macLast.letIn()
    await eventually { visit.carried == first.tally.carried + second.tally.carried + third.tally.carried }
  }

  @Test("a visit's data goes on as a standby takes over from a silent link")
  func carriedOverStandby() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (standby, macAgain, closeStandby) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeStandby()
    }
    first.tally.sent(10_000)
    standby.tally.sent(20_000)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(standby)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    // Let in, then silent: no clock probe is answered, so a second on, the session dials a standby, which takes over.
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    await eventually { clock.sleeping == 2 + ManualClock.sessionWaits }
    clock.advance(by: .seconds(1))
    try await macAgain.letIn()
    await eventually { visit.carried == first.tally.carried + standby.tally.carried }
    visit.disconnect()
  }

  @Test("a visit's data starts from nothing as the Mac is opened again after Disconnect")
  func carriedAfterDisconnect() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    first.tally.sent(10_000)
    second.tally.sent(20_000)
    let (_, visit) = try await studioOpen(mac, dials: [.success(first), .success(second)])
    #expect(visit.carried == first.tally.carried)
    visit.disconnect()
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await macAgain.letIn()
    await eventually { visit.carried == second.tally.carried }
    visit.disconnect()
  }

  @Test("a visit's data starts from nothing as it is paired again")
  func carriedAfterPairAgain() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    first.tally.sent(10_000)
    let otherKey = Result<Link, LinkError>.failure(.otherKey("Studio"))
    let (_, visit) = try await studioOpen(mac, dials: [.success(first), otherKey, otherKey])
    closeFirst()
    await eventually { visit.visiting == nil }
    #expect(visit.carried == first.tally.carried)
    visit.send(.pairAgain)
    await eventually { visit.carried == .zero }
  }

  @Test("a visit opened again after it ended sends on files and input of its own, not the closed ones it ended with")
  func openAgain() async throws {
    let front = try await recordedFront(dials: [.failure(.unreachable("work")), .failure(.unreachable("work"))])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { visit.visiting == nil }
    let (files, input) = (visit.files, visit.input)
    visit.send(.again)
    #expect(visit.files !== files)
    #expect(visit.input !== input)
  }

  @Test("a visit paired again sends on files and input of its own, not the closed ones it ended with")
  func pairAgain() async throws {
    let front = try await recordedFront(dials: [.failure(.otherKey("work")), .failure(.otherKey("work"))])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { visit.visiting == nil }
    let (files, input) = (visit.files, visit.input)
    visit.send(.pairAgain)
    await eventually { visit.files !== files }
    #expect(visit.files !== files)
    #expect(visit.input !== input)
  }

  @Test(
    "a visit draws a name, icon or control shortcut chosen meanwhile at once, and opens with the stats as chosen"
  )
  func followsChoices() async throws {
    let front = try await recordedFront(dials: [.failure(.unreachable("Studio"))])
    front.facts.showsStats = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.visiting == nil }
    #expect(visit.shown?.chrome.showsStats == true)
    #expect(visit.menu.showsStats)
    #expect(visit.shown?.icon == .macStudio)
    let id = try #require(visit.shown?.choiceID)
    front.facts.looks.keep(MacLook(name: "Office", icon: .iMac), for: id)
    await eventually { visit.shown?.chrome.name == "Office" }
    #expect(visit.shown?.icon == .iMac)
    let chosen = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    front.facts.shortcut = chosen
    await eventually { visit.shown?.chrome.controlNote.keys == chosen.capped }
  }

  @Test("the menu named for the visited Mac is heard to change as a Mac opens")
  func macMenuNameObserved() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    #expect(visit.macMenuName == nil)
    let changed = Recorder<Bool>()
    withObservationTracking {
      _ = visit.macMenuName
    } onChange: {
      changed.record(true)
    }
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    #expect(changed.all == [true])
    #expect(visit.macMenuName == "Studio")
  }

  @Test("the Mac's items say to go back to the picture while it is covered, and to let go while a key is held")
  func macItemsCoveredOrHolding() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    #expect(visit.macAvailability(reaches: false, holding: false)?.reason != MacMenuWords.covered)
    visit.cover(true)
    #expect(visit.macAvailability(reaches: false, holding: false)?.reason == MacMenuWords.covered)
    #expect(visit.macAvailability(reaches: false, holding: true)?.sends == false)
    visit.cover(false)
    #expect(visit.macAvailability(reaches: false, holding: false)?.reason != MacMenuWords.covered)
  }

  @Test("checking the Mac's items and the way out builds no chrome and no files, as the window shows them already")
  func macItemsBuildNothing() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    let read = front.factsRead
    let paused = visit.macAvailability(reaches: true, holding: false)
    let title = visit.leaveTitle
    visit.cover(true)
    let covered = visit.macAvailability(reaches: true, holding: false)
    let held = visit.macAvailability(reaches: true, holding: true)
    visit.cover(false)
    let away = visit.macAvailability(reaches: false, holding: false)
    #expect(front.factsRead == read)
    #expect(paused?.reason == MacMenuWords.paused)
    #expect(title == ViewerWords.disconnect)
    #expect(covered?.reason == MacMenuWords.covered)
    #expect(held?.reason == MacMenuWords.covered)
    #expect(away?.reason == MacMenuWords.paused)
  }

  @Test("a visit begun by a scan says so, and pairs by its code with nothing to compare")
  func scanned() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "studio.local", called: "Studio", expecting: nil, invite: .sample(for: studioKey))
    #expect(visit.shown?.scanned == true)
    try #require(await mac.saysHello())
    try await mac.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await mac.control.receive() else {
      Issue.record("no proof of the code came")
      return
    }
    await eventually { visit.shown?.chrome.message?.title == ViewerWords.waitingTitle("Studio") }
    #expect(visit.shown?.chrome.message?.code == nil)
  }

  @Test("a Mac known only by its code is dialled again with it for a minute from the read, then only scanned again")
  func codeLasts() async throws {
    let failures = [Result<Link, LinkError>](repeating: .failure(.unreachable("Studio")), count: 2)
    let front = try await recordedFront(dials: failures)
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "studio.local", called: "Studio", expecting: nil, invite: .sample(for: studioKey))
    await eventually { visit.shown?.ended == true }
    #expect(visit.shown?.chrome.message?.action?.event == .again)
    clock.advance(by: Invites.lasting)
    visit.send(.again)
    await eventually { visit.shown?.chrome.message?.action?.event == .scanAgain }
  }

  @Test("a code for another Mac than the one paired there ends with Close alone, and nothing from it dials or forgets")
  func codeForAnotherMac() async throws {
    let dialled = Recorder<String>()
    let (identity, store) = try await home(paired: [studio])
    let front = RecordedFront(identity: identity, store: store) { address, name, _, _, _ throws(LinkError) in
      dialled.record(address)
      throw .unreachable(name)
    }
    let visit = Visit(front: front.front, clock: clock)
    let invite = Invite.sample(for: KeyHash.sample("someone else"), host: "Studio.local")
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey, invite: invite)
    await eventually { visit.shown?.ended == true }
    let message = try #require(visit.shown?.chrome.message)
    #expect(message.title == ViewerWords.codeForAnotherMac)
    #expect(message.action?.event == .close)
    #expect(message.secondary == nil)
    visit.send(.pairAgain)
    visit.send(.scanAgain)
    await settle()
    #expect(dialled.all.isEmpty)
    #expect(await store.macs == [studio])
  }

  @Test("Pair Again after another Mac answered a scan compares a code, as the scanned one is gone with the ending")
  func pairAgainComparesCode() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: KeyHash.sample("another Mac"))
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.failure(.otherKey("Studio")), .success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey, invite: .sample(for: studioKey))
    await eventually { visit.shown?.chrome.message?.secondary?.event == .pairAgain }
    visit.send(.pairAgain)
    try #require(await mac.saysHello())
    try await mac.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairCommit = try await mac.control.receive() else {
      Issue.record("the scanned code was still carried")
      return
    }
  }

  @Test("once the Mac lets this device in the code is let go, so a reconnect carries none")
  func reconnectCarriesNoCode() async throws {
    let (first, firstMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, secondMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await recordedFront(dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "studio.local", called: "Studio", expecting: nil, invite: .sample(for: studioKey))
    try #require(await firstMac.saysHello())
    try await firstMac.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairInvite = try await firstMac.control.receive() else {
      Issue.record("no proof of the code came")
      return
    }
    try await firstMac.control.send(.pairResult(PairResult(allowed: true)))
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    try #require(await secondMac.saysHello())
    try await secondMac.control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairCommit = try await secondMac.control.receive() else {
      Issue.record("the scanned code was still carried")
      return
    }
  }

  @Test("They Don't Match cancels the dial before it answers no")
  func codesDifferCancels() async throws {
    let quiets = Recorder<Int>()
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey, quiet: { quiets.record(1) })
    defer { close() }
    let front = try await recordedFront(dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try await mac.pairByHand()
    await eventually { visit.shown?.chrome.message?.action?.event == .codesMatch }
    visit.send(.codesDiffer)
    await #expect(throws: LinkError.self) {
      try await mac.control.receive()
    }
    await settle()
    #expect(quiets.all.isEmpty)
    #expect(visit.shown?.ended == true)
  }

  @Test("a visit left behind is answered no")
  func leftBehindAnsweredNo() async throws {
    let (first, _, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, mac, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await recordedFront { address, _, _, _, _ in address == "Studio.local" ? first : second }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    visit.connect(to: "Work.local", called: "Work", expecting: nil)
    try await mac.pairByHand()
    await eventually { visit.shown?.chrome.message?.action?.event == .codesMatch }
    async let leftBehind = visit.confirm(1, SampleCode.code)
    await settle()
    #expect(visit.shown?.chrome.message?.action?.event == .codesMatch)
    visit.send(.codesMatch)
    #expect(await leftBehind == false)
    #expect(visit.shown?.chrome.message?.action?.event != .codesMatch)
  }

  @Test("a visit opened by an address is the paired Mac's whose key let it in, and the paired Macs are read again")
  func addressBecomesPairedMac() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    #expect(visit.shown?.choiceID == ListedMac.choiceID(key: studioKey))
    #expect(visit.shown?.chrome.name == "Studio")
    #expect(visit.shown?.typed == true)
    #expect(front.calls.contains(.changed))
  }

  @Test("only an address no paired Mac is known at is asked to be checked when nobody answers")
  func knownMacNeverMistyped() async throws {
    let strangers = try await recordedFront(dials: [])
    let stranger = Visit(front: strangers.front, clock: clock)
    stranger.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    await eventually { stranger.shown?.ended == true }
    #expect(stranger.shown?.chrome.message?.body == ViewerWords.typedCantReach)
    let knowns = try await recordedFront(dials: [])
    let known = Visit(front: knowns.front, clock: clock)
    known.connect(to: "100.64.0.7", called: "Studio", expecting: studioKey, typed: true)
    await eventually { known.shown?.ended == true }
    #expect(known.shown?.chrome.message?.body != ViewerWords.typedCantReach)
  }

  @Test("a reconnect expects the key that let this device in")
  func reconnectExpectsLearnedKey() async throws {
    let (first, firstMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, secondMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    // Stored at its own address with the route typed, so nothing but the visit pins its key there.
    var studio = studio
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let asked = Recorder<KeyHash?>()
    let front = try await recordedFront(paired: [studio]) { _, _, _, key, _ in
      asked.record(key)
      return asked.all.count == 1 ? first : second
    }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await firstMac.letIn()
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    try #require(await secondMac.saysHello())
    #expect(asked.all == [nil, studioKey])
  }

  @Test("a paused visit holds no loop and keeps its picture paused")
  func pausedHoldsNoLoop() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let dials = Recorder<Int>()
    let closed = Recorder<Int>()
    let front = try await recordedFront(paired: [studio]) { name, _, _, _, _ throws(LinkError) in
      dials.record(1)
      guard dials.all.count == 1 else {
        throw .unreachable(name)
      }
      return link
    }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn { closed.record(1) }
    await eventually { visit.shown?.letIn == true }
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    await pause(visit)
    await eventually { !closed.all.isEmpty }
    clock.advance(by: .seconds(600))
    #expect(clock.sleeping == 0)
    #expect(dials.all.count == 1)
    #expect(visit.shown?.letIn == true)
    #expect(visit.shown?.ended == false)
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    #expect(!front.calls.contains(.end))
  }

  @Test(
    "a visit says how long its first picture took once, with what came before its dial, and again when carried on",
    .enabled(if: Frame.pictureDecodes)
  )
  func firstPicture() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    let asked = FirstPicture(asked: .milliseconds(30))
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey, counting: asked)
    try await mac.showPicture()
    await eventually { visit.shown?.onStage == true }
    try await mac.control.send(.notice(.locked))
    await eventually { visit.shown?.chrome.status == ViewerWords.lockedState }
    let firstLine = "First picture in 30 ms over unknown: dial 30, let in 0, started 0, drawn 0"
    #expect(front.firstPictures.map(\.line) == [firstLine])
    await pause(visit)
    visit.resume()
    try await macAgain.showPicture()
    await eventually { front.firstPictures.count == 2 }
    let carriedOn = "First picture in 0 ms over unknown, carried on: let in 0, started 0, drawn 0"
    #expect(front.firstPictures.last?.line == carriedOn)
  }

  @Test("a resumed visit comes back reconnecting, not connecting, and dials the Mac again")
  func resumedReconnects() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let (front, visit) = try await studioOpen(mac, dials: [.success(first), .success(second)])
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    await pause(visit)
    let paused = front.calls.count
    visit.resume()
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    try await macAgain.letIn()
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.count == paused + 5 }
    #expect(Array(front.calls[paused...]) == [.begin, .cover(false), .changed, .newSession, .display(builtIn.id)])
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
  }

  @Test("a resumed visit whose first dial fails tries again as after a drop")
  func resumedRetries() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let dials: [Result<Link, LinkError>] = [.success(first), .failure(.unreachable("Studio")), .success(second)]
    let (front, visit) = try await studioOpen(mac, dials: dials)
    await pause(visit)
    visit.resume()
    // The dial after the one that failed reaches the Mac, and the visit goes on there.
    try await macAgain.letIn()
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.newSession) }
    #expect(visit.shown?.ended == false)
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    #expect(!front.calls.contains(.end))
  }

  @Test("a visit paused and resumed in the same turn carries on, dialling the Mac again")
  func resumedAtOnce() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let (front, visit) = try await studioOpen(mac, dials: [.success(first), .success(second)])
    visit.pause()
    visit.resume()
    try await macAgain.letIn()
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.newSession) }
    #expect(visit.shown?.ended == false)
  }

  @Test("what the paused session still says as its link winds down never reaches the visit")
  func pausedSessionUnheard() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    // Let in without a task answering, so only the test reads what the session says.
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    let drained = visit.pause()
    // The session still runs as it drains: it hears the notice, then answers the probe after it.
    try await mac.control.send(.notice(.locked))
    try await mac.control.send(.clockProbe(ClockProbe(id: 7, sent: 42)))
    var answered = false
    while !answered {
      if case .clockReply(let reply) = try await mac.control.receive() {
        answered = reply.id == 7
      }
    }
    await settle(turns: 100)
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
  }

  // Pauses the visit, moving its clock past the wait for a last copy, once only that and the paused session wait on
  // it.
  private func pause(_ visit: Visit) async {
    let drained = visit.pause()
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    await clock.passLastCopy(beside: ManualClock.sessionWaits)
    await drained?.value
  }

  @Test("the Mac's pointer shape reaches a picture that draws its own pointer, an action refused there between")
  func told() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)], drawsPointer: true)
    try await mac.control.send(.pointerShape(.iBeam))
    for _ in 0..<2 {
      try await mac.control.send(.actionOff(ActionOff(.notificationCenter)))
    }
    try await mac.control.send(.actionOff(ActionOff(.apps)))
    try await mac.control.send(.pointerShape(.pointingHand))
    await eventually { front.shapes == [.iBeam, .pointingHand] }
    visit.disconnect()
  }

  @Test("held keys repeat at macOS's own pace as a visit opens, then at each pace the Mac says, in turn")
  func keyRepeatPace() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let (front, visit) = try await studioOpen(mac, dials: [.success(link)])
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    try await mac.control.send(.keyRepeatPace(quick))
    await eventually { front.paces == [.standard, quick] }
    try await mac.control.send(.keyRepeatPace(.off))
    await eventually { front.paces == [.standard, quick, .off] }
    visit.disconnect()
  }

  @Test("a picture that stands its layer over each generation is told each new one once, in turn")
  func generationsPlaced() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    front.placesGenerations = true
    front.drawsPointer = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    let corner = Region(x: 0, y: 0, width: 9, height: 9)
    let whole = StreamStarted(generation: 1, display: 1, width: 1206, height: 784)
    let part = StreamStarted(generation: 2, display: 1, width: 1206, height: 784, region: corner)
    for started in [whole, part, part] {
      try await mac.control.send(.streamStarted(started))
    }
    // A pointer's shape is heard after the generations, in the order they came.
    try await mac.control.send(.pointerShape(.iBeam))
    await eventually { front.shapes == [.iBeam] }
    #expect(front.placed == [1, 2])
    visit.disconnect()
  }

  @Test("a start of the same picture for a newer viewport, as for the same size told again, isn't placed again")
  func samePictureNotPlacedAgain() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    front.placesGenerations = true
    front.drawsPointer = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    for answers: UInt32 in [1, 2] {
      try await mac.control.send(
        .streamStarted(StreamStarted(generation: 1, display: 1, width: 1206, height: 784, answers: answers))
      )
    }
    // Heard after the starts, in the order they came.
    try await mac.control.send(.pointerShape(.iBeam))
    await eventually { front.shapes == [.iBeam] }
    #expect(visit.state.watched?.stream?.answers == 2)
    #expect(front.placed == [1])
    visit.disconnect()
  }

  @Test("choosing another display holds the pictures of the one placed until the Mac starts one that is placed")
  func displayChoiceHoldsPictures() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    front.placesGenerations = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    let first = StreamStarted(generation: 1, display: 1, width: 1206, height: 784)
    try await mac.control.send(.streamStarted(first))
    await eventually { front.placed == [1] }
    let gate = try #require(visit.sessionGate)
    #expect(gate.passes(1) {})
    visit.send(.showDisplay(2))
    #expect(!gate.passes(1) {})
    try await mac.control.send(.streamStarted(StreamStarted(generation: 2, display: 2, width: 1206, height: 678)))
    await eventually { front.placed == [1, 2] }
    #expect(gate.passes(2) {})
    visit.send(.showDisplay(1))
    // The display first shown started again as it was: placed again, as nothing of it may draw until it is.
    try await mac.control.send(.streamStarted(first))
    await eventually { front.placed == [1, 2, 1] }
    #expect(gate.passes(1) {})
    visit.disconnect()
  }

  @Test("a Mac opened while warm is capped from its first session")
  func cappedFromFirstSession() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let workKey = KeyHash.sample("Work")
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let work = PairedMac(name: "Work", address: "Work.local", key: workKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio, work], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studioMac.welcome()
    await eventually { visit.shown?.letIn == true }
    visit.cap(.thirty)
    #expect(try await capHeard(on: studioMac) == .thirty)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await workMac.welcome()
    #expect(try await capHeard(on: workMac) == .thirty)
  }

  @Test("a visit hands its cap to the session after a reconnect")
  func cappedAfterReconnect() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.cap(.fifteen)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    #expect(try await capHeard(on: mac) == .fifteen)
    closeFirst()
    try await macAgain.welcome()
    #expect(try await capHeard(on: macAgain) == .fifteen)
  }

  @Test("a visit that wants focus says so to the session after a reconnect, before its first viewport")
  func focusAfterReconnect() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { closeSecond() }
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    visit.wantFocus(true)
    #expect(try await focusWantedHeard(on: mac) == true)
    closeFirst()
    try await macAgain.welcome()
    #expect(try await focusWantedHeard(on: macAgain) == true)
  }

  @Test("a visit hands its quiet time to the session after a reconnect, which lets the screen sleep by it")
  func quietAfterReconnect() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { closeSecond() }
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    front.awake = .screen(quietAfter: .seconds(300))
    let visit = Visit(front: front.front, clock: clock)
    visit.sleepScreen(after: .seconds(2))
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    let studioAgain = AnsweringMac(macAgain)
    try await studioAgain.letIn()
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    // The moment before Connecting would have shown passes first, beside the session and the wait over the paused
    // picture.
    await eventually { clock.sleeping == ManualClock.sessionWaits + 2 }
    clock.advance(by: Visit.connectingDelay)
    // A frame as big as a typed letter's, which needn't decode to count.
    let change = Frame(
      id: 1,
      generation: 1,
      flags: .keyFrame,
      qp: 30,
      capturedAt: 1,
      encodedAt: 2,
      parameterSets: [],
      units: Data(count: 2_000)
    )
    try await macAgain.video.send(try #require(change))
    // The session judges the screen once a second on the visit's clock: lit at the first judgement after a change
    // came, and let go once the picture has been still for the two seconds asked, whichever second the change fell in.
    await clock.pass(.seconds(1), answeredBy: studioAgain)
    await eventually { visit.screenAwake }
    await clock.pass(.seconds(3), answeredBy: studioAgain)
    await eventually { !visit.screenAwake }
    #expect(visit.shown?.ended == false)
    visit.disconnect()
  }

  // The first frame cap the Mac hears, which a session says before anything else of its picture.
  private func focusWantedHeard(on mac: Link) async throws -> Bool? {
    while true {
      switch try await mac.control.receive() {
      case .focusWanted(let said):
        return said.wanted
      case .viewport:
        return nil
      default:
        break
      }
    }
  }

  private func capHeard(on mac: Link) async throws -> FrameCap? {
    while true {
      switch try await mac.control.receive() {
      case .frameCap(let cap):
        return cap
      case .viewport:
        return nil
      default:
        break
      }
    }
  }

  // A visit to Studio, a paired Mac, which `mac` let in on the first of `dials`.
  private func studioOpen(
    _ mac: Link,
    dials: [Result<Link, LinkError>],
    drawsPointer: Bool = false
  ) async throws -> (RecordedFront, Visit) {
    let front = try await recordedFront(paired: [studio], dials: dials)
    front.drawsPointer = drawsPointer
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.shown?.letIn == true }
    return (front, visit)
  }

  // A front end for this Mac, paired with `paired`, whose dials find `dials` in turn.
  private func recordedFront(
    paired: [PairedMac] = [],
    dials: [Result<Link, LinkError>]
  ) async throws -> RecordedFront {
    let (identity, store) = try await home(paired: paired)
    return RecordedFront(identity: identity, store: store, dials: dials)
  }

  // A front end for this Mac, paired with `paired`, whose dials go as `dial` says.
  private func recordedFront(
    paired: [PairedMac] = [],
    dial: @escaping ViewerSession.Dial
  ) async throws -> RecordedFront {
    let (identity, store) = try await home(paired: paired)
    return RecordedFront(identity: identity, store: store, dial: dial)
  }

  // This Mac's certificate, and its paired Macs.
  private func home(paired: [PairedMac]) async throws -> (Identity, PairedMacsStore) {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    return (identity, store)
  }

  // The chrome while the picture is on its way, with several displays to choose from.
  private func shows(_ display: DisplayInfo, at scale: ViewerScale = .fit, stats: Bool = false) -> Drawn {
    Drawn(status: ViewerWords.connectingState, scale: scale, showsStats: stats, display: display.name)
  }
}
