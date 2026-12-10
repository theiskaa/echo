import CryptoKit
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct VisitTests {
  private typealias Drawn = RecordedFront.Drawn

  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Home".utf8))))
  private let studioKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Studio".utf8))))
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

  @Test("a visit that gets in tells its picture each display, scale, cover, drag and reconnect in turn, and lets it go")
  func orderWhenIn() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (third, macLast, closeThird) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeSecond()
      closeThird()
    }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second), .success(third)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    visit.show(scale: .actual)
    visit.send(.showDisplay(1))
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
    try await letIn(macAgain)
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.filter { $0 == .display(studioDisplay.id) }.count == 3 }
    visit.disconnect()
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(macLast)
    await eventually { visit.shown?.letIn == true }
    async let left: Void = visit.leave()
    // Once it let go: the leaving's own wait, and both visits left letting their last copy come.
    await eventually { visit.visiting == nil && clock.sleeping == 3 }
    clock.advance(by: .seconds(1))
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
        .newSession, .display(builtIn.id), .draw(shows(builtIn)),
        .scale(.actual), .draw(shows(builtIn, at: .actual)), .display(studioDisplay.id), .scale(.actual),
        .scale(.fit), .draw(shows(builtIn)),
        .display(studioDisplay.id), .draw(shows(studioDisplay)),
        .cover(true), .cover(false), .draw(shows(studioDisplay, stats: true)),
        .dragOut,
        .draw(reconnecting), .newSession, .display(studioDisplay.id),
        .endDrag, .end, .changed,
      ]
    #expect(front.calls == shown + opening + [.endDrag, .end, .changed])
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

  @Test("a visit draws a name or control shortcut chosen meanwhile at once, and opens with the stats as chosen")
  func followsChoices() async throws {
    let front = try await recordedFront(dials: [.failure(.unreachable("Studio"))])
    front.facts.showsStats = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await eventually { visit.visiting == nil }
    #expect(visit.shown?.chrome.showsStats == true)
    #expect(visit.menu.showsStats)
    let id = try #require(visit.shown?.choiceID)
    front.facts.looks.keep(MacLook(name: "Office"), for: id)
    await eventually { visit.shown?.chrome.name == "Office" }
    let chosen = ControlShortcut(keyCode: KeyCode.c, character: "c", modifiers: [.control, .option])
    front.facts.shortcut = chosen
    await eventually { visit.shown?.chrome.controlNote.keys == chosen.capped }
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
    for _ in 0..<1_000 {
      await Task.yield()
    }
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
    async let leftBehind = visit.confirm(1)
    for _ in 0..<1_000 {
      await Task.yield()
    }
    #expect(visit.shown?.chrome.message?.action?.event == .codesMatch)
    visit.send(.codesMatch)
    #expect(await leftBehind == false)
    #expect(visit.shown?.chrome.message?.action?.event != .codesMatch)
  }

  @Test("a visit opened by an address is the paired Mac's whose key let it in, and the paired Macs are read again")
  func addressBecomesPairedMac() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await letIn(mac)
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
    var studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    studio.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 7]))]
    let asked = Recorder<KeyHash?>()
    let front = try await recordedFront(paired: [studio]) { _, _, _, key, _ in
      asked.record(key)
      return asked.all.count == 1 ? first : second
    }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    try await letIn(firstMac)
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    guard case .hello = try await secondMac.control.receive() else {
      Issue.record("no second hello came")
      return
    }
    #expect(asked.all == [nil, studioKey])
  }

  @Test("a paused visit holds no loop and keeps its picture paused")
  func pausedHoldsNoLoop() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let dials = Recorder<Int>()
    let closed = Recorder<Int>()
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio]) { name, _, _, _, _ throws(LinkError) in
      dials.record(1)
      guard dials.all.count == 1 else {
        throw .unreachable(name)
      }
      return link
    }
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac) { closed.record(1) }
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

  @Test("a resumed visit comes back reconnecting, not connecting, and dials the Mac again")
  func resumedReconnects() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    try await mac.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.display(builtIn.id)) }
    await pause(visit)
    let paused = front.calls.count
    visit.resume()
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    try await letIn(macAgain)
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.count == paused + 4 }
    #expect(Array(front.calls[paused...]) == [.begin, .cover(false), .newSession, .display(builtIn.id)])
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
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(
      paired: [studio],
      dials: [.success(first), .failure(.unreachable("Studio")), .success(second)]
    )
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    await pause(visit)
    visit.resume()
    // The dial after the one that failed reaches the Mac, and the visit goes on there.
    try await letIn(macAgain)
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
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    visit.pause()
    visit.resume()
    try await letIn(macAgain)
    try await macAgain.control.send(.displays(Displays(firstOf: [builtIn, studioDisplay])))
    await eventually { front.calls.contains(.newSession) }
    #expect(visit.shown?.ended == false)
  }

  @Test("what the paused session still says as its link winds down never reaches the visit")
  func pausedSessionUnheard() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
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
    for _ in 0..<100 {
      await Task.yield()
    }
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .seconds(1))
    await drained?.value
  }

  // Pauses the visit, moving its clock past the wait for a last copy, once it waits on nothing else.
  private func pause(_ visit: Visit) async {
    let drained = visit.pause()
    #expect(visit.shown?.chrome.status == ViewerWords.reconnectingState)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .seconds(1))
    await drained?.value
  }

  @Test("the Mac's pointer shape reaches a picture that draws its own pointer, an action refused there between")
  func told() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(link)])
    front.drawsPointer = true
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    try await mac.control.send(.pointerShape(.iBeam))
    for _ in 0..<2 {
      try await mac.control.send(.actionOff(ActionOff(.notificationCenter)))
    }
    try await mac.control.send(.actionOff(ActionOff(.apps)))
    try await mac.control.send(.pointerShape(.pointingHand))
    await eventually { front.shapes == [.iBeam, .pointingHand] }
    visit.disconnect()
  }

  @Test("a Mac opened while warm is capped from its first session")
  func cappedFromFirstSession() async throws {
    let (first, studioMac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let workKey = KeyHash(bytes: Data(SHA256.hash(data: Data("Work".utf8))))
    let (second, workMac, closeSecond) = Link.memoryPair(viewer: homeKey, host: workKey)
    defer {
      closeFirst()
      closeSecond()
    }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let work = PairedMac(name: "Work", address: "Work.local", key: workKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio, work], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await welcome(on: studioMac)
    await eventually { visit.shown?.letIn == true }
    visit.cap(.thirty)
    #expect(try await capHeard(on: studioMac) == .thirty)
    visit.connect(to: "Work.local", called: "Work", expecting: workKey)
    try await welcome(on: workMac)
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
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    let visit = Visit(front: front.front, clock: clock)
    visit.cap(.fifteen)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await welcome(on: mac)
    #expect(try await capHeard(on: mac) == .fifteen)
    closeFirst()
    try await welcome(on: macAgain)
    #expect(try await capHeard(on: macAgain) == .fifteen)
  }

  @Test("a visit hands its quiet time to the session after a reconnect, which lets the screen sleep by it")
  func quietAfterReconnect() async throws {
    let (first, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (second, macAgain, closeSecond) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { closeSecond() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await recordedFront(paired: [studio], dials: [.success(first), .success(second)])
    front.awake = .screen(quietAfter: .seconds(300))
    let visit = Visit(front: front.front, clock: clock)
    visit.sleepScreen(after: .seconds(2))
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await letIn(mac)
    await eventually { visit.shown?.letIn == true }
    closeFirst()
    try await letIn(macAgain)
    // The session judges the screen once a second on its own clock, the real one: lit at the first judgement after
    // a change came, and let go by the third, so the waits allow turns for some seconds. A frame as big as a typed
    // letter's, which needn't decode to count.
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
    await eventually(turns: 1_000_000) { visit.screenAwake }
    await eventually(turns: 3_000_000) { !visit.screenAwake }
    visit.disconnect()
  }

  // The Mac lets this one in, and answers nothing after.
  private func welcome(on mac: Link) async throws {
    guard case .hello = try await mac.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await mac.control.send(.welcome(Welcome(name: "Studio", paired: true)))
  }

  // The first frame cap the Mac hears, which a session says before anything else of its picture.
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

  // The Mac lets this one in, then answers every clock probe at once, so the link never falls silent; `closed` is
  // called once the link has closed.
  private func letIn(_ mac: Link, closed: @escaping @Sendable () -> Void = {}) async throws {
    guard case .hello = try await mac.control.receive() else {
      Issue.record("no hello came")
      return
    }
    try await mac.control.send(.welcome(Welcome(name: "Studio", paired: true)))
    // Unstructured: answers until the link closes, as the test ends or drops it.
    Task {
      while let message = try? await mac.control.receive() {
        if case .clockProbe(let probe) = message {
          let now = HostTime.now()
          try? await mac.control.send(.clockReply(ClockReply(answering: probe, received: now, replied: now)))
        }
      }
      closed()
    }
  }

  // The chrome while the picture is on its way, with several displays to choose from.
  private func shows(_ display: DisplayInfo, at scale: ViewerScale = .fit, stats: Bool = false) -> Drawn {
    Drawn(status: ViewerWords.connectingState, scale: scale, showsStats: stats, display: display.name)
  }
}
