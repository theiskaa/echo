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
    front.facts.keysCapped = "⌃ ⌥ C"
    await eventually { visit.shown?.chrome.controlNote.keys == "⌃ ⌥ C" }
  }

  // A front end for this Mac, paired with `paired`, whose dials find `dials` in turn.
  private func recordedFront(
    paired: [PairedMac] = [],
    dials: [Result<Link, LinkError>]
  ) async throws -> RecordedFront {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    return RecordedFront(identity: identity, store: store, dials: dials)
  }

  // The Mac lets this one in, then answers every clock probe at once, so the link never falls silent.
  private func letIn(_ mac: Link) async throws {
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
    }
  }

  // The chrome while the picture is on its way, with several displays to choose from.
  private func shows(_ display: DisplayInfo, at scale: ViewerScale = .fit, stats: Bool = false) -> Drawn {
    Drawn(status: ViewerWords.connectingState, scale: scale, showsStats: stats, display: display.name)
  }
}
