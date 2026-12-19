import AppKit
import EchoFront
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoMac
@testable import EchoUI

/// Where the Mac's zoom rests and what it asks as it gets there: a pinch let go between near stops, 100% at the other
/// Mac's own pixels, Fit asked at once, a moving view, a new room, another display, and the keys while controlling.
extension PicturePaneZoomTests {
  // A display whose Fit in the pane's room is about 90%, near 100%.
  private static let near = DisplayInfo(
    id: 3,
    name: "Sidecar Display",
    pixelWidth: 1200,
    pixelHeight: 735,
    pointWidth: 1200,
    pointHeight: 735
  )

  // The display under `point` of what shows, as shares of it.
  func share(under point: CGPoint, in pane: PicturePane) -> CGPoint {
    let offset = pane.scrolledTo
    let size = pane.shownSize
    return CGPoint(x: (point.x + offset.x) / size.width, y: (point.y + offset.y) / size.height)
  }

  @Test("a pinch let go slowly past 100% where Fit is near it rests where it was let go", arguments: [1, 2])
  func pinchRestsPastActual(scale: CGFloat) throws {
    let pane = pane(showing: Self.near.scaled(by: scale), scale: scale)
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    #expect(fit > 0.85 && fit < 1)
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 0)
    pane.movePinch(1.6 / fit - 1, time: 1)
    pane.endPinch(time: 2)
    let value = try #require(pane.zooms.laidOut)
    #expect(abs(value - 1.6) < 0.001)
    #expect(pane.zooms.zoom.value(fit: fit) == value)
  }

  @Test("a pinch let go where it stands rests there at once, with no spring that moves nothing")
  func stillPinchRestsAtOnce() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 0)
    pane.movePinch(0.3, time: 0.1)
    let shown = try #require(pane.shownValue)
    pane.endPinch(time: 1)
    #expect(pane.settleLink == nil)
    #expect(pane.zooms.phase.isIdle)
    #expect(pane.zooms.laidOut == shown)
  }

  @Test("100% and Fit chosen while a picture shows each set off on the settle spring, 100% opening at the top left")
  func choiceSprings() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let asked = try #require(told.last)
    let started = StreamStarted(generation: 1, display: display.id, width: asked.width, height: asked.height)
    #expect(await pane.started(started))
    pane.show(scale: .actual)
    guard case .settling(_, _, _, .hand) = pane.zooms.phase else {
      Issue.record("no settle to 100%")
      return
    }
    #expect(pane.zooms.zoom == .fit)
    pane.stepSettle(at: 10, after: .zero)
    #expect(pane.zooms.zoom == .zoomed(1))
    #expect(pane.scrolledTo == .zero)
    #expect(kept[display.id] != nil)
    pane.show(scale: .fit)
    guard case .settling(_, _, _, .hand) = pane.zooms.phase else {
      Issue.record("no settle to Fit")
      return
    }
    pane.stepSettle(at: 20, after: 10)
    #expect(pane.laysOutFit)
    #expect(standings.last == .fit)
    #expect(kept[display.id] == nil)
  }

  @Test("100% reached from a zoom near it asks the other Mac afresh at its own pixels", arguments: [1, 2])
  func actualAsksFullPixels(scale: CGFloat) throws {
    let display = display.scaled(by: scale)
    let pane = pane(showing: display, scale: scale)
    defer { pane.end() }
    pane.zoom(to: .zoomed(0.9), about: nil)
    pane.zoom(to: .zoomed(1), about: nil)
    let asked = try #require(told.last)
    let region = try #require(asked.region)
    let full = round(CGFloat(display.pixelWidth) * CGFloat(Pointer.share(region.width)))
    #expect(abs(CGFloat(asked.width) - full) <= 2)
  }

  @Test("a picture that comes as a settle moves is judged at the zoom it rests at, as on an iPad or iPhone")
  func judgedWhereItRests() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.zoom(to: .zoomed(0.9), about: nil)
    pane.stepSettle(at: 0.05, after: 0.04)
    let between = try #require(pane.shownValue)
    #expect(between < 0.9)
    #expect(abs(pane.restingSpans(nil) - CGFloat(display.pixelWidth) * 0.9) < 0.5)
  }

  @Test("a picture that comes as a pinch shows the view larger than laid out is judged at the zoom the pinch shows")
  func judgedWherePinchShows() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 0)
    pane.movePinch(1, time: 0.01)
    let shown = try #require(pane.shownValue)
    #expect(pane.zooms.laidOut == nil)
    #expect(abs(pane.restingSpans(nil) - CGFloat(display.pixelWidth) * shown) < 0.5)
  }

  @Test("100% chosen while a spring away from it shows another zoom lays 100% out again and asks for its pixels")
  func actualAfterInterruptedSpring() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.show(scale: .actual)
    pane.zoom(to: .zoomed(0.9), about: nil)
    pane.stepSettle(at: 0.05, after: 0.04)
    let between = try #require(pane.shownValue)
    #expect(between < 1)
    pane.show(scale: .actual)
    #expect(pane.zooms.laidOut == 1)
    #expect(pane.zooms.zoom == .zoomed(1))
    let asked = try #require(told.last)
    let region = try #require(asked.region)
    let full = round(CGFloat(display.pixelWidth) * CGFloat(Pointer.share(region.width)))
    #expect(abs(CGFloat(asked.width) - full) <= 2)
  }

  @Test("Actual Size from a zoom past a Fit above 100% comes to 100% in one press", arguments: [1, 2])
  func actualUnderFitInOnePress(scale: CGFloat) throws {
    // A display of 800 by 450 of this Mac's points, so Fit is a little above 100%.
    let small = DisplayInfo(id: 4, name: "Small", pixelWidth: 800, pixelHeight: 450, pointWidth: 800, pointHeight: 450)
    let pane = pane(showing: small.scaled(by: scale), scale: scale)
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    #expect(fit > 1 && fit * 1.2 < PictureZoom.most)
    pane.zoom(to: .zoomed(fit * 1.2), about: nil)
    #expect(pane.zooms.laidOut != nil)
    pane.show(scale: .actual)
    #expect(pane.zooms.laidOut == 1)
  }

  @Test("Actual Size where Fit is above 100% is told as 100%, and stays at 100% as the room grows")
  func actualUnderFitTold() throws {
    // A display of 800 by 450 of this Mac's points, so Fit is a little above 100%.
    let small = DisplayInfo(id: 4, name: "Small", pixelWidth: 800, pixelHeight: 450, pointWidth: 800, pointHeight: 450)
    let pane = pane(showing: small)
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    pane.zoom(to: .zoomed(fit * 1.2), about: nil)
    pane.show(scale: .actual)
    #expect(standings.last?.scale == .actual)
    #expect(standings.last?.between == false)
    pane.frame = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.layoutSubtreeIfNeeded()
    #expect(pane.zooms.laidOut == 1)
    #expect(standings.last?.scale == .actual)
  }

  @Test("a screen of another scale whose Fit overtakes the zoom tells Fit and hides the map, the room unchanged")
  func backingScaleTellsFit() throws {
    let pane = pane()
    defer { pane.end() }
    pane.step(in: true)
    #expect(pane.map.shows)
    let fit = try #require(pane.fitValue)
    // As a screen of another scale makes Fit larger than the zoom laid out, the room the same.
    pane.zooms.laidOut = fit * 0.9
    pane.viewDidChangeBackingProperties()
    #expect(pane.zooms.zoom == .fit)
    #expect(standings.last == .fit)
    #expect(!pane.map.shows)
  }

  @Test("opened at a zoom kept for the display, a click on the map asks at once for all of it at Fit")
  func reopenedAsksWholeAtOnce() throws {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    #expect(told.last?.region != nil)
    pane.map.clicked()
    #expect(told.last?.region == nil)
    guard case .settling = pane.zooms.phase else {
      Issue.record("no settle under way")
      return
    }
  }

  @Test(
    "opened zoomed, a click on the map sets off at once as far as the picture showing covers, and on once the whole display's picture shows"
  )
  func reopenedGoesToEdge() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    let laidOut = try #require(pane.zooms.laidOut)
    pane.map.clicked()
    #expect(pane.settleLink != nil)
    // Every step of the way shows only what the picture showing covers, up to its edge, where it waits.
    for time in [0.05, 0.1, 0.2, 0.4, 2] where pane.settleLink != nil {
      pane.stepSettle(at: time, after: .zero)
      let shown = try #require(pane.shownPart?.rect)
      #expect(MoveAsk.covers(shown, drawn: pane.placing.shownShare, whole: false))
    }
    #expect(pane.settleLink == nil)
    #expect(try #require(pane.zooms.laidOut) < laidOut / 1.2)
    #expect(pane.zooms.onward != nil)
    #expect(await pane.started(try wholeStarted(generation: 2)))
    try draw(2, on: pane)
    await eventually { pane.zooms.onward == nil }
    #expect(pane.settleLink != nil)
    #expect(pane.aimedZoom == .fit)
  }

  @Test(
    "a second click on the map at the edge of the picture showing waits there still for the whole display's picture"
  )
  func secondClickWaitsAtEdge() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    pane.map.clicked()
    pane.stepSettle(at: 2, after: .zero)
    let edge = pane.zooms.laidOut
    #expect(await pane.started(try wholeStarted(generation: 2)))
    pane.map.clicked()
    #expect(pane.settleLink == nil)
    #expect(pane.zooms.laidOut == edge)
    try draw(2, on: pane)
    await eventually { pane.settleLink != nil }
  }

  @Test("a zoom out held at the edge goes on only as the picture it asked for shows, not as another part's shows")
  func otherRevealKeepsHold() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    let crop = try #require(pane.placing.shown?.region)
    pane.map.clicked()
    // A part asked before shows meanwhile.
    let other = StreamStarted(generation: 2, display: display.id, width: 900, height: 600, region: crop)
    #expect(await pane.started(other))
    try draw(2, on: pane)
    await eventually { pane.placing.shown?.generation == 2 }
    #expect(pane.zooms.onward != nil)
    #expect(await pane.started(try wholeStarted(generation: 3)))
    try draw(3, on: pane)
    await eventually { pane.zooms.onward == nil }
  }

  @Test("with Reduce Motion, a zoom out past the picture showing is at once at its edge, and at Fit once it shows")
  func reduceMotionGoesToEdge() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: true)
    defer { pane.end() }
    let laidOut = try #require(pane.zooms.laidOut)
    pane.map.clicked()
    let edge = try #require(pane.zooms.laidOut)
    #expect(edge < laidOut / 1.2)
    let shown = try #require(pane.shownPart?.rect)
    #expect(MoveAsk.covers(shown, drawn: pane.placing.shownShare, whole: false))
    #expect(await pane.started(try wholeStarted(generation: 2)))
    #expect(pane.zooms.laidOut == edge)
    try draw(2, on: pane)
    await eventually { pane.zooms.laidOut == nil }
    #expect(pane.zooms.zoom == .fit)
  }

  @Test("with Reduce Motion, a click on the map again while the whole display's picture is due never puts off its ask")
  func heldAgainStillAsks() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: true)
    defer { pane.end() }
    let start = clock.now
    pane.map.clicked()
    await clock.until(asleepUntil: start.advanced(by: Motion.zoomOutHold))
    clock.advance(by: .milliseconds(20))
    // The whole display starts, and its first picture is due by 1520 ms.
    #expect(await pane.started(try wholeStarted(generation: 2)))
    await clock.until(asleepUntil: start.advanced(by: .milliseconds(20) + Motion.firstPictureWait))
    clock.advance(by: .milliseconds(980))
    pane.map.clicked()
    await clock.until(asleepUntil: start.advanced(by: .milliseconds(1000) + Motion.zoomOutHold))
    #expect(pane.zooms.settleHold != nil)
    let asked = told.count
    clock.advance(by: .milliseconds(520))
    await eventually { told.count > asked }
    #expect(told.last?.region == nil)
    #expect(pane.zooms.settleHold != nil)
  }

  @Test("a zoom out held afresh waits its most from the click that held it afresh, the wait before let go")
  func heldAfreshWaitsAfresh() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    let start = clock.now
    let firstCap = start.advanced(by: Motion.zoomOutHold)
    pane.map.clicked()
    await clock.until(asleepUntil: firstCap)
    clock.advance(by: .milliseconds(20))
    // The whole display starts, and none of its pictures draws.
    #expect(await pane.started(try wholeStarted(generation: 2)))
    clock.advance(by: .milliseconds(980))
    pane.map.clicked()
    let secondCap = start.advanced(by: .milliseconds(1000) + Motion.zoomOutHold)
    await clock.until(asleepUntil: secondCap)
    #expect(!clock.sleeps(until: firstCap))
    clock.advance(by: .milliseconds(500))
    #expect(pane.zooms.onward != nil)
    clock.advance(by: .milliseconds(1000))
    await eventually { pane.zooms.onward == nil }
  }

  @Test("a zoom out held at the edge whose picture never comes goes on once it has waited its most, and not before")
  func heldSpringCapped() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    pane.map.clicked()
    await clock.until(asleep: Motion.zoomOutHold)
    clock.advance(by: Motion.zoomOutHold - .milliseconds(1))
    #expect(pane.zooms.onward != nil)
    clock.advance(by: .milliseconds(1))
    await eventually { pane.zooms.onward == nil }
    #expect(pane.aimedZoom == .fit)
  }

  @Test(
    "a zoom out held at the edge goes on as a newer generation of the part it asked for shows, the first never drawn"
  )
  func newerGenerationReleases() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    pane.map.clicked()
    #expect(await pane.started(try wholeStarted(generation: 2)))
    // As a second Zoom Out asks for all of it again at other pixels, before the first's picture draws.
    #expect(await pane.started(try wholeStarted(generation: 3)))
    try draw(3, on: pane)
    await eventually { pane.zooms.onward == nil }
  }

  @Test("a zoom out held at the edge goes on as a new session begins, whose generations are numbered afresh")
  func newSessionReleases() async throws {
    let pane = try await reopenedShowingCrop(reduceMotion: false)
    defer { pane.end() }
    pane.map.clicked()
    #expect(await pane.started(try wholeStarted(generation: 2)))
    #expect(pane.zooms.onward != nil)
    pane.newSession()
    #expect(pane.zooms.onward == nil)
    #expect(pane.settleLink != nil)
  }

  @Test("a second click on the map once the whole display's coarse picture drew, nothing more asked, starts at once")
  func nothingAskedSettlesAtOnce() async throws {
    // The part's picture as sharp as the screen, so the whole display's coarse first picture waits to sharpen.
    let pane = try await reopenedShowingCrop(reduceMotion: false, width: 4096)
    defer { pane.end() }
    pane.map.clicked()
    #expect(await pane.started(try wholeStarted(generation: 2)))
    try draw(2, on: pane, qp: 40)
    await eventually { !pane.placing.drawn.awaitsFirst(of: 2) }
    #expect(pane.placing.shown?.generation == 1)
    let asked = told.count
    pane.map.clicked()
    #expect(told.count == asked)
    #expect(pane.settleLink != nil)
  }

  // A pane opened at the zoom kept for its display, 2x, whose first picture, of a part, shows.
  func reopenedShowingCrop(reduceMotion: Bool, width: Int = 8) async throws -> PicturePane {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let pane = pane(reduceMotion: reduceMotion)
    let crop = try #require(told.last?.region)
    let first = StreamStarted(generation: 1, display: display.id, width: 900, height: 600, region: crop)
    #expect(await pane.started(first))
    try draw(1, on: pane, width: width)
    await eventually { pane.placing.shown?.generation == 1 }
    return pane
  }

  // The start of all of the display, as last asked.
  func wholeStarted(generation: UInt32) throws -> StreamStarted {
    let whole = try #require(told.last)
    #expect(whole.region == nil)
    return StreamStarted(generation: generation, display: display.id, width: whole.width, height: whole.height)
  }

  // Draws a picture of `generation` in the pane.
  func draw(_ generation: UInt32, on pane: PicturePane, width: Int = 8, qp: UInt8 = 22) throws {
    let context = try #require(
      CGContext(
        data: nil,
        width: width,
        height: 8,
        bitsPerComponent: 8,
        bytesPerRow: .zero,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
      )
    )
    let image = try #require(context.makeImage())
    pane.placing.drawn.drew(image, PictureTag(generation: generation, frame: 1, qp: qp))
  }

  @Test("a drag across the map asks for a part only where it leaves what is drawn, once, and where it rests")
  func moveAsksOnce() async throws {
    let pane = pane()
    defer { pane.end() }
    pane.show(scale: .actual)
    let region = try #require(told.last?.region)
    let started = StreamStarted(generation: 1, display: display.id, width: 900, height: 600, region: region)
    #expect(await pane.started(started))
    let before = told.count
    for middle in [CGPoint(x: 0.9, y: 0.9), CGPoint(x: 0.1, y: 0.9), CGPoint(x: 0.9, y: 0.1), CGPoint(x: 0.2, y: 0.2)] {
      pane.map.dragged(middle)
    }
    #expect(told.count == before + 1)
    pane.map.lifted()
    #expect(told.count == before + 2)
    let rests = try #require(pane.shownPart?.rect)
    let asked = try #require(told.last?.region)
    let part = CGRect(
      x: Pointer.share(asked.x),
      y: Pointer.share(asked.y),
      width: Pointer.share(asked.width),
      height: Pointer.share(asked.height)
    )
    #expect(part.contains(rests))
  }

  @Test(
    "a glide at the edge asks only where what shows leaves what is drawn, and again where it stops",
    arguments: [1, 2]
  )
  func glideAsksOnce(scale: CGFloat) async throws {
    let display = display.scaled(by: scale)
    let pane = pane(showing: display, scale: scale)
    defer { pane.end() }
    pane.show(scale: .actual)
    let region = try #require(told.last?.region)
    let started = StreamStarted(generation: 1, display: display.id, width: 900, height: 600, region: region)
    #expect(await pane.started(started))
    let before = told.count
    pane.picture.onGlide(true)
    var shown = pane.picture.visibleRect
    for _ in 0..<4 {
      shown.origin.x += shown.width / 2
      pane.picture.scrollToVisible(shown)
    }
    #expect(told.count == before + 1)
    pane.picture.onGlide(false)
    #expect(told.count == before + 2)
  }

  @Test("a zoom the room's Fit grows past comes to Fit, and the visit is told")
  func roomTellsZoom() throws {
    let pane = pane()
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    pane.zoom(to: .zoomed(fit * 1.1), about: nil)
    #expect(standings.last?.between == true)
    pane.frame = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.layoutSubtreeIfNeeded()
    #expect(pane.laysOutFit)
    #expect(standings.last == .fit)
  }

  @Test("a spring out to a zoom the room's Fit grows past on its way rests at Fit, the map hidden and the visit told")
  func springRestsAtGrownFit() throws {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    pane.zoom(to: .zoomed(fit * 1.1), about: nil)
    pane.stepSettle(at: 0.05, after: 0.04)
    #expect(pane.settleLink != nil)
    pane.frame = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.layoutSubtreeIfNeeded()
    pane.stepSettle(at: 10, after: 0.05)
    #expect(pane.settleLink == nil)
    #expect(pane.zooms.zoom == .fit)
    #expect(standings.last == .fit)
    #expect(!pane.map.shows)
  }

  @Test("a glide that stops as another display shows keeps nothing for that display, whose zoom kept stays")
  func glideStopsForItsDisplay() throws {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let otherKept = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    kept[other.id] = otherKept
    let pane = pane()
    defer { pane.end() }
    let window = NSWindow(contentRect: pane.frame, styleMask: .titled, backing: .buffered, defer: false)
    window.contentView = pane
    pane.picture.isTakingInput = true
    // The pointer rests at the edge of what shows, so the picture glides.
    let shown = pane.picture.visibleRect
    let edge = pane.picture.convert(CGPoint(x: shown.maxX - 1, y: shown.midY), to: nil)
    let move = try #require(
      NSEvent.mouseEvent(
        with: .mouseMoved,
        location: edge,
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: .zero,
        clickCount: .zero,
        pressure: .zero
      )
    )
    pane.picture.mouseMoved(with: move)
    #expect(pane.zooms.glides == display.id)
    // The other display shows, which stops the glide on the first.
    pane.show(display: other)
    #expect(pane.zooms.glides == nil)
    #expect(kept[other.id] == otherKept)
  }

  @Test("another display hides the map of the one before, and one of a new shape at Fit has the window follow it")
  func otherDisplayAtFit() {
    let pane = pane()
    defer { pane.end() }
    pane.step(in: true)
    #expect(pane.map.shows)
    let shaped = reshaped.count
    pane.show(display: other)
    #expect(!pane.map.shows)
    #expect(reshaped.count == shaped + 1)
    #expect(reshaped.last == other)
  }

  @Test("after the room grows to the screen, a pinch keeps the place under the pointer where it is", arguments: [1, 2])
  func pinchAnchorsAfterFullScreen(scale: CGFloat) {
    let pane = pane(showing: display.scaled(by: scale), scale: scale)
    defer { pane.end() }
    pane.show(scale: .actual)
    pane.frame = NSRect(x: 0, y: 0, width: 1512, height: 950)
    pane.layoutSubtreeIfNeeded()
    pane.map.dragged(PaneZooming.centre)
    pane.map.lifted()
    #expect(pane.scrolledTo.x > 0)
    let point = CGPoint(x: 300, y: 200)
    let before = share(under: point, in: pane)
    pane.beginPinch(at: point, time: 0)
    // At every step of the pinch, not only its last.
    for step in 1...4 {
      pane.movePinch(0.1, time: TimeInterval(step))
      let after = share(under: point, in: pane)
      #expect(abs(after.x - before.x) < 0.002)
      #expect(abs(after.y - before.y) < 0.002)
    }
  }

  @Test("⌘+ and ⌘- reach no menu while control is chosen and the picture takes no input, and do while watching")
  func zoomKeysWhileControlChosen() throws {
    let pane = pane()
    defer { pane.end() }
    let window = NSWindow(contentRect: pane.frame, styleMask: .titled, backing: .buffered, defer: true)
    window.contentView = pane
    let plus = try Self.command("+", shift: true, code: 24)
    let minus = try Self.command("-", shift: false, code: 27)
    // The window offers a key with Command to its views before the main menu sees it.
    #expect(!window.performKeyEquivalent(with: plus))
    #expect(!window.performKeyEquivalent(with: minus))
    pane.apply(PreviewStates.controlling)
    pane.cover(true)
    #expect(!pane.picture.isTakingInput)
    #expect(window.performKeyEquivalent(with: plus))
    #expect(window.performKeyEquivalent(with: minus))
  }

  // A key typed with Command, and Shift where `shift` says.
  private static func command(_ key: String, shift: Bool, code: UInt16) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: shift ? [.command, .shift] : [.command],
        timestamp: .zero,
        windowNumber: .zero,
        context: nil,
        characters: key,
        charactersIgnoringModifiers: key,
        isARepeat: false,
        keyCode: code
      )
    )
  }

  @Test("a generation started while a zoom settles is drawn at its own pixels at once, not after the settle")
  func settleDrawsAtOnce() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.step(in: true)
    guard case .settling = pane.zooms.phase else {
      Issue.record("no settle under way")
      return
    }
    let asked = try #require(told.last)
    let started = StreamStarted(
      generation: 1,
      display: display.id,
      width: asked.width,
      height: asked.height,
      region: asked.region
    )
    #expect(await pane.started(started))
    pane.stepSettle(at: 0.1, after: 0.09)
    #expect(pane.metalLayer.drawableSize == CGSize(width: Int(asked.width), height: Int(asked.height)))
  }
}

extension PicturePaneZoomTests {
  @Test("a slow pinch from Fit asks the other Mac once, ahead of the fingers' lift, for the zoom it reaches")
  func slowPinchAsksAhead() throws {
    let pane = pane(showing: display.scaled(by: 2), scale: 2)
    defer { pane.end() }
    let asked = told.count
    let atFit = try #require(told.last)
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 0)
    // A third again in about a second and a half, past which the picture asked at Fit shows clearly coarse.
    for step in 1...100 {
      clock.advance(by: .milliseconds(16))
      pane.movePinch(exp(0.3 / 60) - 1, time: TimeInterval(step) / 60)
    }
    #expect(told.count == asked + 1)
    // Near Fit the part with its margin is most of the display, so all of it comes, at the pixels of the zoom ahead.
    let ahead = try #require(told.last)
    #expect(ahead.region == nil)
    #expect(CGFloat(ahead.width) >= CGFloat(atFit.width) * PinchAsk.soft)
  }

  @Test("once a pinch asked ahead its moves wait for no pause, and the fingers lifting end the wait under way")
  func pinchPauseEnds() throws {
    let pane = pane(showing: display.scaled(by: 2), scale: 2)
    defer { pane.end() }
    let asked = told.count
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 0)
    for step in 1...100 {
      clock.advance(by: .milliseconds(16))
      pane.movePinch(exp(0.3 / 60) - 1, time: TimeInterval(step) / 60)
    }
    #expect(told.count == asked + 1)
    #expect(pane.zooms.pinchPause == nil)
    pane.endPinch(time: 2)
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 3)
    pane.movePinch(0.01, time: 3.1)
    #expect(pane.zooms.pinchPause != nil)
    pane.endPinch(time: 3.2)
    #expect(pane.zooms.pinchPause == nil)
  }

  @Test("a fast pinch from Fit asks the other Mac nothing until the fingers lift")
  func fastPinchStaysLocal() throws {
    let pane = pane(showing: display.scaled(by: 2), scale: 2)
    defer { pane.end() }
    let asked = told.count
    pane.beginPinch(at: CGPoint(x: 500, y: 300), time: 0)
    for step in 1...20 {
      clock.advance(by: .milliseconds(16))
      pane.movePinch(exp(2.5 / 60) - 1, time: TimeInterval(step) / 60)
    }
    #expect(told.count == asked)
    pane.endPinch(time: 1)
    #expect(told.count == asked + 1)
  }
}
