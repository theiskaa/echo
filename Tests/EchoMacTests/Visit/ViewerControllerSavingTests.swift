import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac
@testable import EchoViewer

@MainActor
@Suite(.serialized)
final class ViewerControllerSavingTests {
  private let choices = PreferenceStore.inMemory()
  // Moved only to let a visit leave: each dial waits on it until the visit is left.
  private let still = ManualClock()

  @Test("this Mac's signals are followed only while a visit is under way")
  func followedWhileUnderWay() async throws {
    let script = SignalScript()
    let controller = waiting(Preferences(choices), signals: script.signals)
    #expect(!script.isFollowed)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    await leave(controller)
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
    await leave(controller)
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
    await leave(controller)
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
    await leave(controller)
  }

  @Test("a hot Mac's stats say why it saves and the visit's data, and nothing shows on the picture")
  func statsWithoutNote() async throws {
    let preferences = Preferences(choices)
    preferences.showStats = true
    let script = SignalScript()
    let studio = KeyHash.sample("Studio")
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: studio)
    defer { close() }
    let controller = make(preferences, signals: script.signals) { _, _, _, _, _ throws(LinkError) in link }
    try await controller.visit.front.store.remember(
      PairedMac(name: "Studio", address: "Studio.local", key: studio, mayConnectHere: false)
    )
    controller.visit.connect(to: "Studio.local", called: "Studio", expecting: studio)
    try await host.showPicture()
    await eventually { controller.visit.shown?.letIn == true }
    // The pane in no window draws nothing on the GPU: the session hears the sample picture drawn as the renderer tells.
    await eventually { controller.visit.session != nil }
    let drawn = PictureTag(generation: 1, frame: 0, qp: 0, isKey: true, isSharpening: false)
    await controller.visit.session?.pictureDrawn(drawn)
    await eventually { controller.visit.shown?.chrome.hasPicture == true }
    script.say { $0.heat = .hot }
    await eventually { controller.visit.frameCap == .fifteen }
    let hot = StatsLine(label: ViewerWords.saving, value: ViewerWords.savingReason(.hot, here: .mac))
    await eventually { controller.visit.shown?.chrome.statsLines.contains(hot) == true }
    let chrome = try #require(controller.visit.shown?.chrome)
    #expect(chrome.statsLines.contains { $0.label == ViewerWords.thisVisit })
    #expect(chrome.note == nil)
    await leave(controller)
  }

  @Test("a visit that ends just before the controller goes stops this Mac's signals all the same")
  func goneJustAfterTheEnd() async {
    let script = SignalScript()
    var controller: ViewerController? = waiting(Preferences(choices), signals: script.signals)
    controller?.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { script.isFollowed }
    controller?.visit.disconnect()
    controller = nil
    await eventually { !script.isFollowed }
  }

  @Test("Save Energy turned off after its controller went changes nothing for a visit that outlasts the controller")
  func choiceAfterTheController() async {
    let preferences = Preferences(choices)
    let visit = waiting(preferences, signals: SignalScript().signals).visit
    // Told in the turn that would have brought the change to what the controller saved.
    let told = Told<Bool>()
    let choice = follow {
      preferences.saveEnergy
    } apply: {
      told.record($0)
    }
    defer { choice.stop() }
    preferences.saveEnergy = false
    await told.until { told.last == false }
    #expect(visit.front.facts().saving?.saveEnergy == true)
  }

  // The main window's controller on a real pane, whose every dial waits until the visit is left.
  private func waiting(_ preferences: Preferences, signals: DeviceSignals) -> ViewerController {
    make(preferences, signals: signals) { [still] _, name, _, _, _ async throws(LinkError) in
      try? await still.sleep(for: .seconds(600))
      throw .unreachable(name)
    }
  }

  // The main window's controller on a real pane, its waits and the heat's steps on a clock only the test moves.
  private func make(
    _ preferences: Preferences,
    signals: DeviceSignals,
    dial: @escaping ViewerSession.Dial
  ) -> ViewerController {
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
      dial: dial,
      signals: signals,
      clock: still,
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
  }

  // Leaves the visit, its let go given its time on the test's clock.
  private func leave(_ controller: ViewerController) async {
    async let left: Void = controller.visit.leave()
    await still.until(asleep: .milliseconds(100))
    still.advance(by: .milliseconds(100))
    await left
  }
}
