import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// A new session asks for no display until it knows the Mac's: a resize the window reports before then, as the paused
/// picture's after a reconnect, is held back, so it never asks for a display the session then has to go back on.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitUnaskedResizeTests {
  private let clock = ManualClock()
  private let studioKey = KeyHash.sample("Studio")
  private let first = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let second = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test("a resize before the session asked for a display tells the Mac nothing; one after it does")
  func heldUntilAsked() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    let mac = AnsweringMac(host)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    await eventually { visit.session != nil }
    visit.resize(Viewport(display: 1, width: 64, height: 64))
    try await host.control.send(.displays(Displays(firstOf: [first, second])))
    await eventually { visit.state.watched?.displays.count == 2 }
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    await eventually { mac.viewports.last?.display == 2 }
    #expect(mac.viewports.map(\.display) == [2])
  }

  @Test(
    "a resize of a display other than the one asked for, as the picture before lays out late, tells the Mac nothing"
  )
  func otherDisplayHeld() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: studioKey)
    defer { close() }
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    let mac = AnsweringMac(host)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letIn()
    try await host.control.send(.displays(Displays(firstOf: [first, second])))
    await eventually { visit.state.watched?.displays.count == 2 }
    visit.send(.showDisplay(2))
    visit.resize(Viewport(display: 1, width: 64, height: 64))
    visit.resize(Viewport(display: 2, width: 64, height: 64))
    await eventually { mac.viewports.last?.display == 2 }
    // The first viewport of the session: none was numbered before it.
    #expect(mac.viewports.map(\.ask) == [1])
  }
}
