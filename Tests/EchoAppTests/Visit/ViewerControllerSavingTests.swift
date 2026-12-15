import EchoFront
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoApp

@MainActor
@Suite(.serialized)
final class ViewerControllerSavingTests {
  private let choices = PreferenceStore.inMemory()
  // Never advanced: each dial waits on it until the visit is left.
  private let still = ManualClock()

  @Test("this Mac's signals are followed only while a visit is under way")
  func followedWhileUnderWay() async throws {
    let script = SignalScript()
    let controller = waiting(Preferences(choices), signals: script.signals)
    #expect(!script.isFollowed)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    await controller.visit.leave()
    await eventually { !script.isFollowed }
    #expect(script.follows == 1)
  }

  @Test("Low Power Mode asks for 30 pictures a second only with Save Energy on, and a hot Mac for 15 either way")
  func caps() async throws {
    let preferences = Preferences(choices)
    let script = SignalScript()
    let controller = waiting(preferences, signals: script.signals)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    script.say { $0.lowPowerMode = true }
    await eventually { controller.visit.frameCap == .thirty }
    #expect(controller.saving.shown.reason == .lowPowerMode)
    preferences.saveEnergy = false
    await eventually { controller.visit.frameCap == .sixty }
    #expect(controller.saving.shown.reason == nil)
    script.say { $0.heat = .hot }
    await eventually { controller.visit.frameCap == .fifteen }
    #expect(controller.saving.shown.reason == .hot)
    await controller.visit.leave()
  }

  @Test("a metered network asks for the metered sound, and Low Data Mode only with Save Energy on")
  func soundNetwork() async throws {
    let preferences = Preferences(choices)
    let script = SignalScript()
    let controller = waiting(preferences, signals: script.signals)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    script.say { $0.metered = true }
    await eventually { controller.visit.soundNetwork == SoundNetwork(metered: true, lowData: false) }
    script.say { $0.lowDataMode = true }
    await eventually { controller.visit.soundNetwork == SoundNetwork(metered: true, lowData: true) }
    preferences.saveEnergy = false
    await eventually { controller.visit.soundNetwork == SoundNetwork(metered: true, lowData: false) }
    await controller.visit.leave()
  }

  @Test("a hot Mac never lets its screen sleep sooner, as it keeps its display awake itself")
  func screenUntouched() async throws {
    let script = SignalScript()
    let controller = waiting(Preferences(choices), signals: script.signals)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    script.say {
      $0.heat = .hot
      $0.lowPowerMode = true
    }
    await eventually { controller.visit.frameCap == .fifteen }
    #expect(controller.visit.screenQuiet == nil)
    #expect(!controller.saving.shown.sleepsSooner)
    await controller.visit.leave()
  }

  @Test("why a Mac saves shows in its stats, never as a note on the picture")
  func noNote() {
    let hot = SavingShown(reason: .hot, cap: .fifteen, sleepsSooner: false, saveEnergy: true, note: .hot)
    let shown = ViewerController.shown(hot)
    #expect(shown.note == nil)
    #expect(shown.reason == .hot)
    #expect(shown.cap == .fifteen)
  }

  // The main window's controller on a real pane, whose every dial waits until the visit is left.
  private func waiting(_ preferences: Preferences, signals: DeviceSignals) -> ViewerController {
    let identity = Identity.sample("home")
    let thisMac = ThisMac(
      name: "home",
      identity: identity,
      store: PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    )
    return ViewerController(
      thisMac: thisMac,
      preferences: preferences,
      pane: .bare(preferences),
      dial: { [still] _, name, _, _, _ async throws(LinkError) in
        try? await still.sleep(for: .seconds(600))
        throw .unreachable(name)
      },
      signals: signals,
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
  }
}
