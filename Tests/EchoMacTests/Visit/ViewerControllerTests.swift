import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMac

@MainActor
@Suite(.serialized)
final class ViewerControllerTests {
  private let choices = PreferenceStore.inMemory()

  @Test("the main window follows a visit through the controller, from its start to how it ended")
  func follows() async throws {
    let preferences = Preferences(choices)
    let controller = unreachable(preferences)
    var ended: [Bool?] = []
    let following = follow {
      controller.visit.shown?.ended
    } apply: {
      ended.append($0)
    }
    defer { following.stop() }
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { ended.last == true }
    #expect(ended.first == .some(nil))
    #expect(controller.visit.visiting == nil)
    #expect(controller.visit.connection == .idle)
  }

  @Test("the main window's card draws a name or control shortcut chosen meanwhile at once, and stats as chosen")
  func followsChoices() async throws {
    let preferences = Preferences(choices)
    preferences.showStats = true
    let controller = unreachable(preferences)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    await eventually { controller.visit.visiting == nil }
    #expect(controller.visit.shown?.chrome.showsStats == true)
    #expect(controller.visit.menu.showsStats)
    let id = try #require(controller.visit.shown?.choiceID)
    preferences.looks.keep(MacLook(name: "Office"), for: id)
    await eventually { controller.visit.shown?.chrome.name == "Office" }
    preferences.controlShortcut = ControlShortcut(keyCode: 8, character: "c", modifiers: [.control, .option])
    let keys = preferences.controlShortcut.capped
    await eventually { controller.visit.shown?.chrome.controlNote.keys == keys }
  }

  @Test("Show stats, turned on in Settings, shows them on the Mac that is open at once", .timeLimit(.minutes(1)))
  func followsShowStats() async {
    let preferences = Preferences(choices)
    let controller = unreachable(preferences)
    controller.visit.connect(to: "work", called: "work", expecting: nil)
    #expect(controller.visit.shown?.chrome.showsStats == false)
    preferences.showStats = true
    await untilObserved { controller.visit.shown?.chrome.showsStats == true }
  }

  @Test(
    "a Mac opened from here keeps the version Echo there spoke, from its first picture, for an update's warning",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func keepsWireVersion() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: KeyHash.sample("Studio"))
    defer { close() }
    let preferences = Preferences(choices)
    let controller = try await reaching(viewer, preferences)
    controller.visit.connect(to: "Studio.local", called: "Studio", expecting: KeyHash.sample("Studio"))
    try await host.showPicture()
    await eventually { controller.visit.shown?.chrome.hasPicture == true }
    let id = try #require(controller.visit.shown?.choiceID)
    await eventually { preferences.shared.wireVersions[id] == Int(WireVersion.current) }
    #expect(preferences.lastOpened[id] != nil)
  }

  @Test(
    "with Start in Control on in Settings, a Mac opened from here is controlled from its first picture",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func startsInControl() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: KeyHash.sample("Studio"))
    defer { close() }
    let preferences = Preferences(choices)
    preferences.startsInControl = true
    let controller = try await reaching(viewer, preferences)
    controller.visit.connect(to: "Studio.local", called: "Studio", expecting: KeyHash.sample("Studio"))
    try await host.showPicture()
    await untilObserved { controller.visit.shown?.chrome.hasPicture == true }
    #expect(controller.visit.shown?.chrome.mode == .controlling)
  }

  // The main window's controller on a real pane, where no Mac is ever reached.
  private func unreachable(_ preferences: Preferences) -> ViewerController {
    let store = PairedMacsStore(keeping: .unsaved(), seal: Identity.sample("home").seal)
    return controller(preferences, store: store) { _, name, _, _, _ async throws(LinkError) in
      throw .unreachable(name)
    }
  }

  // The main window's controller on a real pane, paired with Studio, which each dial reaches on `link`.
  private func reaching(_ link: Link, _ preferences: Preferences) async throws -> ViewerController {
    let store = PairedMacsStore(keeping: .unsaved(), seal: Identity.sample("home").seal)
    try await store.remember(
      PairedMac(name: "Studio", address: "Studio.local", key: KeyHash.sample("Studio"), mayConnectHere: false)
    )
    return controller(preferences, store: store) { _, _, _, _, _ in link }
  }

  private func controller(
    _ preferences: Preferences,
    store: PairedMacsStore,
    dial: @escaping ViewerSession.Dial
  ) -> ViewerController {
    let thisMac = ThisMac(name: "home", identity: Identity.sample("home"), store: store)
    return ViewerController(
      thisMac: thisMac,
      preferences: preferences,
      pane: .bare(preferences),
      dial: dial,
      signals: .coolMac,
      clock: ManualClock(),
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
  }
}
