import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMac
@testable import EchoUI
@testable import EchoViewer

/// Typing on the main window's pane through a real visit to a Mac on a link in memory: the visit's own rules for Fit
/// and 100%, input routed by a window that says it is key, and what the visit keeps once its picture goes.
@MainActor
@Suite(.serialized)
final class PicturePaneVisitTests {
  private let clock = ManualClock()
  private let window = KeyWindow()
  private let studio = KeyHash.sample("Studio")
  // A 5K display: at Fit in the pane its 13-point text shows at about 5 points.
  private let display = DisplayInfo.retina(id: 1, name: "Studio Display", width: 2560, height: 1440)

  // The main window's controller on a pane in a window that says it is key, whose keys are never caught from this
  // Mac, its visit reaching `link`.
  private func controller(_ preferences: Preferences, link: Link) async throws -> (ViewerController, PicturePane) {
    weak var made: ViewerController?
    let pane = PicturePane(
      preferences: preferences,
      leftOut: HiddenWindows(),
      events: .telling({ made?.visit }, choices: preferences.shared, openPalette: {}),
      window: PaneWindow(
        window: { [window] in window },
        cardMoved: {},
        reshaped: { _ in },
        ended: {},
        controlChanged: {}
      ),
      clock: clock,
      reduceMotion: { true },
      catchesKeys: { false },
      heldFlags: { _ in [] }
    )
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: studio, mayConnectHere: false))
    let controller = ViewerController(
      thisMac: ThisMac(name: "home", identity: identity, store: store),
      preferences: preferences,
      pane: pane,
      dial: { _, _, _, _, _ throws(LinkError) in link },
      signals: .coolMac,
      clock: clock,
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
    made = controller
    return (controller, pane)
  }

  // Opens Studio, which lets this Mac in, shows its 5K display and answers from then on; its first picture is told
  // drawn, as the pane in no window draws nothing on the GPU.
  private func open(_ controller: ViewerController, at host: Link) async throws {
    controller.visit.connect(to: "Studio.local", called: "Studio", expecting: studio)
    try await host.welcome()
    try await host.control.send(.displays(Displays(firstOf: [display])))
    try await host.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 1084, height: 609)))
    host.answer()
    await eventually { controller.visit.session != nil && controller.visit.shown?.letIn == true }
    let drawn = PictureTag(generation: 1, frame: 0, qp: 0, isKey: true, isSharpening: false)
    await controller.visit.session?.pictureDrawn(drawn)
    await eventually { controller.visit.shown?.chrome.hasPicture == true }
  }

  @Test(
    "a key zooms the visit to 100%, focus is asked only while input reaches the Mac, and the picture going keeps Fit"
  )
  func throughTheVisit() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: studio)
    let (controller, pane) = try await controller(preferences, link: link)
    let visit = controller.visit
    try await open(controller, at: host)
    visit.send(.control)
    await eventually { visit.shown?.chrome.mode == .controlling }
    #expect(pane.isControlling)
    #expect(!visit.focusWanted)
    preferences.zoomsToType = true
    await eventually { visit.focusWanted }
    visit.cover(true)
    #expect(!visit.focusWanted)
    visit.cover(false)
    #expect(visit.focusWanted)
    pane.input.typed()
    #expect(visit.state.scale == .actual)
    #expect(pane.scale == .actual)
    try await host.control.send(.notice(.ended))
    await eventually { visit.shown?.ended == true }
    close()
    #expect(visit.state.scale == .fit)
    #expect(!visit.focusWanted)
  }

  @Test("a zoom the person comes to is kept for the visited Mac's display, which shows at it again after another")
  func zoomKeptThroughTheVisit() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: studio)
    defer { close() }
    let (controller, pane) = try await controller(preferences, link: link)
    try await open(controller, at: host)
    pane.step(in: true)
    let left = pane.aimedZoom
    #expect(left != .fit)
    #expect(preferences.shared.keptZoom(display.id, in: controller.visit) != nil)
    pane.show(display: .retina(id: 2, name: "", width: 1280, height: 720))
    #expect(pane.aimedZoom == .fit)
    pane.show(display: display)
    #expect(pane.aimedZoom == left)
  }

  @Test(
    "a display switched to whose start is slow is asked again at the same number, so the start that comes answers it"
  )
  func retryKeepsItsNumber() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let (link, host, close) = Link.memoryPair(viewer: KeyHash.sample("home"), host: studio)
    defer { close() }
    let (controller, _) = try await controller(preferences, link: link)
    let visit = controller.visit
    let mac = AnsweringMac(host)
    let second = DisplayInfo.retina(id: 2, name: "", width: 1280, height: 720)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studio)
    try await mac.letIn()
    try await host.control.send(.displays(Displays(firstOf: [display, second])))
    try await host.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 1084, height: 609)))
    await eventually { visit.shown?.letIn == true && visit.state.watched?.stream != nil }
    // 0 s: B asked for.
    visit.send(.showDisplay(second.id))
    await eventually { mac.viewports.last?.display == second.id }
    let asked = try #require(mac.viewports.last)
    let before = mac.viewports.count
    // 1.5 s: no start yet, so the pane asks for B again.
    await clock.untilSession(asleepBeside: Motion.firstPictureWait)
    await clock.pass(Motion.firstPictureWait, answeredBy: mac)
    await eventually { mac.viewports.count > before }
    #expect(mac.viewports.last == asked)
    // 1.6 s: the start of the first ask comes, and answers the switch.
    let started = StreamStarted(generation: 2, display: 2, width: asked.width, height: asked.height, answers: asked.ask)
    try await host.control.send(.streamStarted(started))
    await eventually { visit.state.watched?.stream?.generation == 2 }
    #expect(visit.state.startedAsked)
  }
}
