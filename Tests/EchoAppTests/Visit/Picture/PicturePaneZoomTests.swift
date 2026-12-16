import AppKit
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoHost
@testable import EchoLink
@testable import EchoUI

/// How the Mac's picture zooms between Fit and twice the other Mac's size: a step at a time from the View menu, back
/// to Fit from the map, moved by a drag in it, kept for each display, and what the other Mac is asked for at each.
@MainActor
final class PicturePaneZoomTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))
  private let clock = ManualClock()
  private let display = DisplayInfo(
    id: 1,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  private let other = DisplayInfo(
    id: 2,
    name: "Studio Display",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )
  // What the pane told: the viewports asked, where its zoom stands, and the zoom kept for each display.
  private var told: [Viewport] = []
  private var standings: [ZoomStanding] = []
  private var kept: [UInt32: KeptZoom] = [:]

  isolated deinit {
    pasteboard.releaseGlobally()
  }

  // A pane showing `display` at Fit, telling the test what it asks and keeps.
  private func pane(reduceMotion: Bool = true) -> PicturePane {
    var events = PaneEvents.none
    events.resized = { [weak self] in self?.told.append($0) }
    events.zoomed = { [weak self] in self?.standings.append($0) }
    let pane = PicturePane(
      preferences: Preferences(PreferenceStore.inMemory()),
      leftOut: HiddenWindows(),
      events: events,
      window: .none,
      clock: clock,
      reduceMotion: { reduceMotion },
      catchesKeys: { false }
    )
    pane.frame = NSRect(x: 0, y: 0, width: 1084, height: 664)
    pane.keptZoom = { [weak self] in self?.kept[$0] }
    pane.keepZoom = { [weak self] display, zoom in self?.kept[display] = zoom }
    pane.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { _ in })
    pane.show(display: display)
    pane.layoutSubtreeIfNeeded()
    return pane
  }

  // Zooms in a step at a time until the pane can't, or `until` says it is there.
  private func zoomIn(_ pane: PicturePane, until: (PicturePane) -> Bool = { _ in false }) {
    for _ in 0..<20 where standings.last?.zoomsIn != false && !until(pane) {
      pane.step(in: true)
    }
  }

  @Test("Zoom In steps a quarter past Fit and tells the visit it stands between Fit and 100%, and Zoom Out comes back")
  func stepInAndOut() throws {
    let pane = pane()
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    pane.step(in: true)
    let value = try #require(pane.zooms.laidOut)
    #expect(abs(value - fit * 1.25) < 0.001)
    #expect(standings.last == ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true))
    pane.step(in: false)
    #expect(pane.laysOutFit)
    #expect(pane.scale == .fit)
    #expect(standings.last == .fit)
  }

  @Test("Zoom In stops on 100%, where neither Fit nor between is told, and ends at twice the other Mac's size")
  func stepStops() throws {
    let pane = pane()
    defer { pane.end() }
    zoomIn(pane) { $0.zooms.zoom == .zoomed(1) }
    #expect(pane.zooms.zoom == .zoomed(1))
    #expect(standings.last?.scale == .actual)
    #expect(standings.last?.between == false)
    zoomIn(pane)
    #expect(pane.zooms.zoom == .zoomed(StageZoom.most))
    #expect(standings.last?.zoomsIn == false)
  }

  @Test("the map shows only past Fit, and a click on it goes back to Fit")
  func mapGoesToFit() {
    let pane = pane()
    defer { pane.end() }
    #expect(!pane.map.shows)
    pane.step(in: true)
    #expect(pane.map.shows)
    pane.map.clicked()
    #expect(pane.laysOutFit)
    #expect(!pane.map.shows)
    #expect(kept[display.id] == nil)
  }

  @Test("the map stands in the top trailing corner just below the speaker")
  func mapUnderSpeaker() {
    let pane = pane()
    defer { pane.end() }
    pane.step(in: true)
    let speakerFoot = pane.bounds.height - ViewerLayout.soundFoot - ZoomHintLook.mapInset
    #expect(pane.map.frame.maxY == speakerFoot)
    #expect(pane.map.frame.maxX == pane.bounds.maxX - ViewerLayout.soundInset)
  }

  @Test("a drag in the map moves the view to have that place in its middle, and its end asks and keeps what shows")
  func mapMovesView() throws {
    let pane = pane()
    defer { pane.end() }
    pane.show(scale: .actual)
    let asked = told.count
    pane.map.dragged(CGPoint(x: 0.6, y: 0.62))
    let middle = try #require(pane.shownPart?.middle)
    #expect(abs(middle.x - 0.6) < 0.01)
    #expect(abs(middle.y - 0.62) < 0.01)
    pane.map.lifted()
    #expect(told.count >= asked)
    let kept = try #require(kept[display.id])
    #expect(abs(kept.middle.x - 0.6) < 0.01)
  }

  @Test("each display opens at the zoom kept for it, and one with none at Fit")
  func keptPerDisplay() throws {
    let pane = pane()
    defer { pane.end() }
    pane.step(in: true)
    let value = try #require(pane.zooms.laidOut)
    pane.show(display: other)
    #expect(pane.laysOutFit)
    #expect(standings.last == .fit)
    pane.show(display: display)
    #expect(pane.zooms.laidOut.map { abs($0 - value) < 0.001 } == true)
    #expect(standings.last?.between == true)
  }

  @Test("zoomed far in, the other Mac is asked for the part that shows at no more than its own pixels, at Fit for all")
  func asksPart() throws {
    let pane = pane()
    defer { pane.end() }
    zoomIn(pane)
    let part = try #require(told.last)
    let region = try #require(part.region)
    #expect(part.width <= display.pixelWidth)
    #expect(Pointer.share(region.width) < 1)
    pane.step(in: false)
    pane.show(scale: .fit)
    #expect(told.last?.region == nil)
  }

  @Test("a step on the spring asks the other Mac at once for where it will rest, and lays out there as it settles")
  func settles() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.show(scale: .actual)
    let asked = told.count
    pane.step(in: true)
    #expect(told.count == asked + 1)
    guard case .settling = pane.zooms.phase else {
      Issue.record("no settle under way")
      return
    }
    pane.stepSettle(at: 0.1, after: 0.09)
    pane.stepSettle(at: 3, after: 2.99)
    #expect(pane.zooms.phase.isIdle)
    #expect(pane.zooms.zoom == .zoomed(1.25))
    #expect(pane.zooms.laidOut == 1.25)
  }

  @Test("the hint says the zoom as it changes, and goes a moment after")
  func hintGoes() async {
    let pane = pane()
    defer { pane.end() }
    pane.show(scale: .actual)
    #expect(pane.hint.shows)
    #expect(pane.hint.words == ViewerWords.actualSizeHint)
    await clock.untilSleeping()
    clock.advance(by: Motion.zoomHintHold)
    await eventually { !pane.hint.shows }
  }

  @Test("the stats stand lower while the map shows, clear of it")
  func statsDrop() {
    let pane = pane()
    defer { pane.end() }
    pane.apply(PreviewStates.controlling)
    pane.step(in: true)
    #expect(pane.statsDrop == ViewerLayout.statsUnderMap)
    pane.step(in: false)
    #expect(pane.statsDrop == .zero)
  }

  @Test("a generation of another display isn't placed, one at the same place goes at once, and a new part hides it")
  func placesGenerations() async throws {
    let pane = pane()
    defer { pane.end() }
    #expect(!(await pane.started(StreamStarted(generation: 1, display: other.id, width: 100, height: 100))))
    #expect(await pane.started(StreamStarted(generation: 2, display: display.id, width: 1084, height: 704)))
    #expect(pane.picture.part == nil)
    #expect(!pane.stills.hidesLayer)
    let region = try #require(Region(x: 1000, y: 1000, width: 20000, height: 20000))
    let started = StreamStarted(generation: 3, display: display.id, width: 924, height: 600, region: region)
    #expect(await pane.started(started))
    #expect(pane.picture.part?.region == region)
    #expect(pane.picture.metalLayer.opacity == .zero)
    #expect(pane.stills.hidesLayer)
  }

  @Test("a new part whose first picture never comes asks for the picture again a few times, then shows what it holds")
  func firstPictureRetries() async throws {
    let pane = pane()
    defer { pane.end() }
    let region = try #require(Region(x: 1000, y: 1000, width: 20000, height: 20000))
    let started = StreamStarted(generation: 3, display: display.id, width: 924, height: 600, region: region)
    #expect(await pane.started(started))
    let asked = told.count
    for _ in 0..<PicturePane.firstPictureTries {
      await clock.untilSleeping()
      clock.advance(by: Motion.firstPictureWait)
    }
    await eventually { told.count >= asked + PicturePane.firstPictureTries }
    await clock.untilSleeping()
    clock.advance(by: Motion.firstPictureWait)
    await eventually { !pane.stills.hidesLayer }
  }
}
