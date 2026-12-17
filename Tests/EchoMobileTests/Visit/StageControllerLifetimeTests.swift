import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoFront
@testable import EchoMobile

@MainActor
struct StageControllerLifetimeTests {
  private let preferences = MobilePreferences(PreferenceStore.inMemory(), kind: .iPad)
  private let clock = ManualClock()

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

  @Test("a stage let go while it keeps the screen lit lets the screen sleep")
  func screenSleepsWithTheStage() async {
    let lit = Recorder<Bool>()
    do {
      let system = StageSystem(keepsScreenLit: { lit.record($0) }, beginTime: { _ in 0 }, endTime: { _ in })
      let stage = makeStage(signals: .cool, system: system)
      stage.enter(.active)
      stage.visit.screenAwake = true
      await eventually { lit.all.last == true }
    }
    #expect(lit.all.last == false)
  }

  private func makeStage(
    signals: DeviceSignals,
    system: StageSystem = .inert
  ) -> StageController {
    let identity = Identity.sample("iPad")
    return StageController(
      device: ThisDevice(identity: identity, store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal)),
      kind: .iPad,
      preferences: preferences,
      seams: .test(
        system: system,
        clock: clock,
        dial: { _, _, _, _, _ throws(LinkError) in throw .closed },
        signals: signals
      ),
      uncover: {},
      onChange: {}
    )
  }
}
