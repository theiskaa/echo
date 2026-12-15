import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import QuartzCore
import Testing

@testable import EchoMobile

/// The picture of a visit on the stage as a device shows it: a Mac that starts its picture at each viewport the stage
/// tells, the session's decoder, the stage's gate by generation, the renderer into the pane's own layer, and the reveal
/// of each generation once its first picture lands there, by the pane's own wiring. Nothing is placed or landed by
/// hand, so a picture that never shows on a device never shows here either. A wait here includes the GPU's and the
/// landing's time, so it is bounded by the test's time limit rather than by turns.
@MainActor
struct StagePictureShowsTests {
  private let suite: TestDefaults

  init() throws {
    suite = try TestDefaults()
  }

  private let viewerKey = KeyHash.sample("iPad")
  private let hostKey = KeyHash.sample("Studio")
  private let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: KeyHash.sample("Studio"),
    mayConnectHere: false
  )
  private let clock = ManualClock()
  private let display = DisplayInfo(id: 1, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)

  @Test(
    "a visit's first picture shows once the Mac starts it at the size the stage asked for",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func firstPictureShows() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await makeStage { _, _, _, _, _ throws(LinkError) in link }
    let mac = StartingMac(host)
    try await open(stage, at: mac)
    await eventually(turns: .max) { shows(stage) }
    await eventually { stage.visit.shown?.chrome.hasPicture == true }
  }

  @Test(
    "a first picture that comes before the Mac says it started shows once it does",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func pictureBeforeItsStartShows() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await makeStage { _, _, _, _, _ throws(LinkError) in link }
    let mac = StartingMac(host, pictureFirst: true)
    try await open(stage, at: mac)
    await eventually(turns: .max) { shows(stage) }
    await eventually { stage.visit.shown?.chrome.hasPicture == true }
  }

  @Test(
    "going to another display and back before the Mac was told shows the picture it still sends",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func backBeforeTheMacWasTold() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await makeStage { _, _, _, _, _ throws(LinkError) in link }
    let mac = StartingMac(host)
    let other = DisplayInfo(id: 2, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    try await open(stage, at: mac, showing: display, other)
    await eventually(turns: .max) { shows(stage) }
    // The person resizes the window meanwhile, which holds what the Mac is told.
    stage.pane.resizing(true)
    stage.visit.send(.showDisplay(1))
    stage.visit.send(.showDisplay(0))
    stage.pane.resizing(false)
    #expect(stage.pane.metalLayer.opacity == 0)
    await eventually(turns: .max) { shows(stage) }
    #expect(mac.viewports.count == 1)
  }

  @Test(
    "a new size of the display shown, at the same shape, shows the Mac's next picture",
    .enabled(if: Frame.pictureDecodes),
    .timeLimit(.minutes(1))
  )
  func newSizeShowsAgain() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await makeStage { _, _, _, _, _ throws(LinkError) in link }
    let mac = StartingMac(host)
    try await open(stage, at: mac)
    await eventually(turns: .max) { shows(stage) }
    let scaled = DisplayInfo(id: 1, name: "", pixelWidth: 128, pixelHeight: 128, pointWidth: 64, pointHeight: 64)
    try await mac.describe([scaled])
    await eventually { stage.pane.shape?.width == 128 }
    #expect(stage.pane.metalLayer.opacity == 0)
    stage.pane.resize(CGSize(width: 64, height: 64), window: CGSize(width: 32, height: 32))
    await eventually(turns: .max) { shows(stage) }
    #expect(mac.viewports.count == 2)
  }

  // Opens Studio on the stage, `mac` letting it in with `displays`, and lays the stage out once the shape of the one
  // shown is known, which tells the Mac the stage's size.
  private func open(_ stage: StageController, at mac: StartingMac, showing displays: DisplayInfo...) async throws {
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    try await mac.letIn(showing: displays.isEmpty ? [display] : displays)
    await eventually { stage.pane.shape != nil }
    stage.pane.resize(CGSize(width: 64, height: 64), window: CGSize(width: 32, height: 32))
  }

  // Whether the stage shows a generation's picture: one was placed, which hid the layer behind its still, and the
  // layer came back as its first picture landed.
  private func shows(_ stage: StageController) -> Bool {
    stage.pane.pictures != nil && stage.pane.metalLayer.opacity == 1
  }

  // A stage paired with Studio, whose dials find what `dial` gives, timed on the test's clock.
  private func makeStage(dial: @escaping ViewerSession.Dial) async throws -> StageController {
    let identity = Identity.sample("iPad")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(studio)
    let stage = StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPad,
      preferences: MobilePreferences(suite.defaults, kind: .iPad),
      seams: .test(clock: clock, dial: dial),
      uncover: {},
      onChange: {}
    )
    return stage
  }
}
