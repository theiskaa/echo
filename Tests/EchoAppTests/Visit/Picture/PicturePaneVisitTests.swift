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

@testable import EchoApp
@testable import EchoFront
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
  private let display = DisplayInfo(
    id: 1,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )

  // The main window's controller on a pane in a window that says it is key, whose keys are never caught from this
  // Mac, its visit reaching `link`.
  private func controller(_ preferences: Preferences, link: Link) async throws -> (ViewerController, PicturePane) {
    weak var made: ViewerController?
    let pane = PicturePane(
      preferences: preferences,
      leftOut: HiddenWindows(),
      events: .telling { made?.visit },
      window: PaneWindow(
        window: { [window] in window },
        cardMoved: {},
        reshaped: { _ in },
        ended: {},
        controlChanged: {}
      ),
      clock: clock,
      reduceMotion: { true },
      catchesKeys: { false }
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
}
