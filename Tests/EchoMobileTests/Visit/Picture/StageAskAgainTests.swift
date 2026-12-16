import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import QuartzCore
import Testing

@testable import EchoFront
@testable import EchoMobile

/// A display switched to on the stage whose start is slow: the stage asks the Mac for it again, by its own timer, at
/// the number it was first asked at, so the start that comes, whenever it does, answers the switch.
@MainActor
struct StageAskAgainTests {
  private let suite: TestDefaults

  init() throws {
    suite = try TestDefaults()
  }

  private let hostKey = KeyHash.sample("Studio")
  private let clock = ManualClock()
  private let display = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
  private let other = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test("a display switched to whose start is slow is asked again at the same number, which the start answers")
  func askedAgainAtItsNumber() async throws {
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: hostKey)
    defer { close() }
    let stage = try await makeStage { _, _, _, _, _ throws(LinkError) in link }
    let mac = AnsweringMac(host)
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    try await mac.letIn()
    try await host.control.send(.displays(Displays(firstOf: [display, other])))
    try await host.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    await eventually { stage.pane.shape != nil }
    stage.pane.resize(CGSize(width: 64, height: 64), window: CGSize(width: 32, height: 32))
    await eventually { mac.viewports.last?.display == display.id }
    // 0 s: the other display asked for.
    stage.visit.send(.showDisplay(other.id))
    await eventually { mac.viewports.last?.display == other.id }
    let asked = try #require(mac.viewports.last)
    let before = mac.viewports.count
    // 1.5 s: no start yet, so the stage asks for it again.
    await clock.untilSession(asleepBeside: Motion.firstPictureWait)
    await clock.pass(Motion.firstPictureWait, answeredBy: mac)
    await eventually { mac.viewports.count > before }
    #expect(mac.viewports.last == asked)
    // 1.6 s: the start of the first ask comes, and answers the switch.
    let started = StreamStarted(generation: 2, display: 2, width: asked.width, height: asked.height, answers: asked.ask)
    try await host.control.send(.streamStarted(started))
    await eventually { stage.visit.state.watched?.stream?.generation == 2 }
    #expect(stage.visit.state.startedAsked)
  }

  // A stage paired with Studio, whose dials find what `dial` gives, timed on the test's clock.
  private func makeStage(dial: @escaping ViewerSession.Dial) async throws -> StageController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false))
    return StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPad,
      preferences: MobilePreferences(suite.defaults, kind: .iPad),
      seams: .test(clock: clock, dial: dial),
      uncover: {},
      onChange: {}
    )
  }
}
