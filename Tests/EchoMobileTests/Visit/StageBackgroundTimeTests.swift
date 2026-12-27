import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Observation
import Testing

@testable import EchoFront
@testable import EchoMobile

@MainActor
struct StageBackgroundTimeTests {
  // The system's side of the time: whether it runs out as it is given, and what was let go, in order.
  @MainActor
  @Observable
  final class System {
    var runsOutAtOnce = false
    var ended: [Int] = []
    private var given = 0

    var grant: BackgroundTime.Grant {
      BackgroundTime.Grant(
        begin: { [self] _, ranOut in
          given += 1
          if runsOutAtOnce {
            ranOut()
          }
          return given
        },
        end: { [self] in ended.append($0) }
      )
    }
  }

  private let viewerKey = KeyHash.sample("iPad")
  private let hostKey = KeyHash.sample("Studio")
  private let clock = ManualClock()
  private let system = System()

  @Test(
    "a copy the Mac makes as a visit paused, or left just before Echo was, lets go of it is written here in that time",
    .timeLimit(.minutes(1)),
    arguments: [false, true]
  )
  func copyLandsInTheTime(left: Bool) async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let time = BackgroundTime(grant: system.grant)
    let written = Recorder<String>()
    let (landed, land) = AsyncStream<String>.makeStream()
    var board = Pasteboard.empty
    board.changeCount = { written.all.count }
    board.put = {
      written.record($0)
      land.yield($0)
    }
    board.writable = { time.isHeld }
    let stage = try await makeStage(time: time, pasteboard: board) { _, _, _, _, _ throws(LinkError) in link }
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    try await host.showPicture()
    await untilObserved { stage.visit.shown?.chrome.hasPicture == true }
    stage.pane.input.keyChanged(true, for: stage)
    stage.visit.send(.control)
    await untilObserved { stage.pane.input.controlling }
    if left {
      stage.visit.disconnect()
    }
    stage.enter(.inactive)
    stage.enter(.background)
    #expect(time.isHeld)
    try await host.control.send(.clipboard(try #require(ClipboardText("made there"))))
    for await _ in landed {
      break
    }
    #expect(written.all == ["made there"])
  }

  @Test("time a paused visit holds is let go of once its link has closed, also where the stage went meanwhile")
  func stageGoesWhileClosing() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let time = BackgroundTime(grant: system.grant)
    do {
      let stage = try await makeStage(time: time) { _, _, _, _, _ throws(LinkError) in link }
      stage.enter(.active)
      stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
      try await host.letIn()
      await untilObserved { stage.visit.shown?.letIn == true }
      stage.enter(.background)
      #expect(time.isHeld)
    }
    await closeLink()
    await untilObserved { system.ended == [1] }
    #expect(!time.isHeld)
  }

  @Test(
    "time that runs out as the paused visit asks for it closes the paused link at once, and is let go of once",
    .timeLimit(.minutes(1))
  )
  func runsOutAtOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    system.runsOutAtOnce = true
    let time = BackgroundTime(grant: system.grant)
    let (closed, closing) = AsyncStream<Void>.makeStream()
    let stage = try await makeStage(time: time) { _, _, _, _, _ throws(LinkError) in link }
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    try await host.letIn { closing.finish() }
    await untilObserved { stage.visit.shown?.letIn == true }
    stage.enter(.background)
    #expect(!time.isHeld)
    for await _ in closed {}
    #expect(system.ended == [1])
  }

  // The paused link closes, a last copy and what came by itself given their time.
  private func closeLink() async {
    await clock.until(asleep: LastCopyRule.copy)
    clock.advance(by: LastCopyRule.fetch)
  }

  private func makeStage(
    time: BackgroundTime,
    pasteboard: Pasteboard = .empty,
    dial: @escaping ViewerSession.Dial
  ) async throws -> StageController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false))
    return StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPad,
      preferences: MobilePreferences(PreferenceStore.inMemory(), kind: .iPad),
      seams: .test(
        system: StageSystem(keepsScreenLit: { _ in }, time: time),
        clock: clock,
        dial: dial,
        pasteboard: pasteboard
      ),
      uncover: {},
      openPalette: {},
      onChange: {}
    )
  }
}
