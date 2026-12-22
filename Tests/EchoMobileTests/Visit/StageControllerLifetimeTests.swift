import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import Testing

@testable import EchoFront
@testable import EchoMobile

@MainActor
struct StageControllerLifetimeTests {
  private let preferences = MobilePreferences(PreferenceStore.inMemory(), kind: .iPad)
  private let clock = ManualClock()
  private let identity = Identity.sample("iPad")

  @Test("a stage let go lets go of what it saves, as Save Energy changes after it")
  func savingGoesWithTheStage() {
    weak var signals: SignalScript?
    do {
      let script = SignalScript()
      signals = script
      _ = makeStage(signals: script.signals)
    }
    preferences.saveEnergy = false
    preferences.saveEnergy = true
    #expect(signals == nil)
  }

  @Test("Save Energy turned off after its stage went changes nothing for a visit that outlasts the stage")
  func choiceAfterTheStage() async {
    let visit = makeStage(signals: .cool).visit
    // Told in the turn that would have brought the change to what the stage saved.
    let told = Told<Bool>()
    let choice = follow { [preferences] in
      preferences.saveEnergy
    } apply: {
      told.record($0)
    }
    defer { choice.stop() }
    preferences.saveEnergy = false
    await told.until { told.last == false }
    #expect(visit.front.facts().saving?.saveEnergy == true)
  }

  @Test("a stage let go while it keeps the screen lit lets the screen sleep")
  func screenSleepsWithTheStage() async {
    let lit = Told<Bool>()
    do {
      let system = StageSystem(keepsScreenLit: { lit.record($0) }, beginTime: { _ in 0 }, endTime: { _ in })
      let stage = makeStage(signals: .cool, system: system)
      stage.enter(.active)
      stage.visit.screenAwake = true
      await lit.until { lit.all.last == true }
    }
    #expect(lit.all.last == false)
  }

  @Test("a stage let go while its visit goes on ends the visit and stops following the device", .timeLimit(.minutes(1)))
  func visitGoesWithTheStage() async throws {
    let studio = KeyHash.sample("Studio")
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: studio)
    defer { close() }
    let followed = FollowedSignals()
    let mac = AnsweringMac(host)
    weak var visit: Visit?
    do {
      let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
      try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: studio, mayConnectHere: false))
      let stage = makeStage(signals: followed.signals, store: store) { _, _, _, _, _ throws(LinkError) in link }
      visit = stage.visit
      stage.enter(.active)
      stage.visit.connect(to: "Studio.local", called: "Studio", expecting: studio)
      try await mac.letIn()
      await Observed.until { stage.visit.shown?.letIn == true }
      await followed.told.until { followed.told.all == [true] }
    }
    #expect(visit?.shown == nil)
    await followed.told.until { followed.told.last == false }
    // The visit's session lasts while its last copy may still come, then its link closes.
    await clock.untilSession(asleepBeside: LastCopyRule.copy)
    await clock.pass(LastCopyRule.copy, answeredBy: mac)
    await host.untilClosed()
    #expect(host.hasEnded)
  }

  @Test("a stage let go while its visit is paused still takes the last copy of the visit it left")
  func pausedVisitKeepsLastCopy() throws {
    let (link, _, close) = Link.memoryPair(viewer: KeyHash.sample("iPad"), host: KeyHash.sample("Studio"))
    defer { close() }
    var visit: Visit?
    let left: Int?
    do {
      let stage = makeStage(signals: .cool) { _, _, _, _, _ throws(LinkError) in link }
      visit = stage.visit
      stage.enter(.active)
      stage.visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
      stage.visit.state.choose(.controlling)
      left = stage.visit.shown?.serial
      stage.enter(.background)
    }
    let kept = try #require(visit)
    let serial = try #require(left)
    #expect(kept.state.writesCopy(from: serial))
  }

  private func makeStage(
    signals: DeviceSignals,
    system: StageSystem = .inert,
    store: PairedMacsStore? = nil,
    dial: @escaping ViewerSession.Dial = { _, _, _, _, _ throws(LinkError) in throw .closed }
  ) -> StageController {
    StageController(
      device: ThisDevice(identity: identity, store: store ?? PairedMacsStore(keeping: .unsaved(), seal: identity.seal)),
      kind: .iPad,
      preferences: preferences,
      seams: .test(
        system: system,
        clock: clock,
        dial: dial,
        signals: signals
      ),
      uncover: {},
      openPalette: {},
      onChange: {}
    )
  }
}
