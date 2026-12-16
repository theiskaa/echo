import AppKit
import EchoFront
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoApp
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
  private func share(under point: CGPoint, in pane: PicturePane) -> CGPoint {
    let offset = pane.scrolledTo
    let size = pane.picture.frame.size
    return CGPoint(x: (point.x + offset.x) / size.width, y: (point.y + offset.y) / size.height)
  }

  @Test("a pinch let go slowly past 100% where Fit is near it rests where it was let go")
  func pinchRestsPastActual() throws {
    let pane = pane(showing: Self.near)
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

  @Test("100% reached from a zoom near it asks the other Mac afresh at its own pixels")
  func actualAsksFullPixels() throws {
    let pane = pane()
    defer { pane.end() }
    pane.zoom(to: .zoomed(0.9), about: nil)
    pane.zoom(to: .zoomed(1), about: nil)
    let asked = try #require(told.last)
    let region = try #require(asked.region)
    let full = round(CGFloat(display.pixelWidth) * CGFloat(Pointer.share(region.width)))
    #expect(abs(CGFloat(asked.width) - full) <= 2)
  }

  @Test("100% chosen while a spring away from it shows another zoom lays 100% out again and asks for its pixels")
  func actualAfterInterruptedSpring() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.show(scale: .actual)
    pane.zoom(to: .zoomed(0.9), about: nil)
    pane.stepSettle(at: 0.05, after: 0.04)
    let between = try #require(pane.zooms.laidOut)
    #expect(between < 1)
    pane.show(scale: .actual)
    #expect(pane.zooms.laidOut == 1)
    #expect(pane.zooms.zoom == .zoomed(1))
    let asked = try #require(told.last)
    let region = try #require(asked.region)
    let full = round(CGFloat(display.pixelWidth) * CGFloat(Pointer.share(region.width)))
    #expect(abs(CGFloat(asked.width) - full) <= 2)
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

  @Test("opened zoomed, a click on the map holds its spring until the whole display's picture shows")
  func reopenedHoldsSpring() async throws {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let crop = try #require(told.last?.region)
    let first = StreamStarted(generation: 1, display: display.id, width: 900, height: 600, region: crop)
    #expect(await pane.started(first))
    pane.map.clicked()
    #expect(pane.settleLink == nil)
    let whole = try #require(told.last)
    let started = StreamStarted(generation: 2, display: display.id, width: whole.width, height: whole.height)
    #expect(await pane.started(started))
    #expect(pane.settleLink == nil)
    let context = try #require(
      CGContext(
        data: nil,
        width: 8,
        height: 8,
        bitsPerComponent: 8,
        bytesPerRow: .zero,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
      )
    )
    let image = try #require(context.makeImage())
    pane.placing.drawn.drew(image, PictureTag(generation: 2, frame: 1, qp: 22))
    await eventually { pane.settleLink != nil }
    // Every step of the spring shows only what a picture placed covers.
    for time in [0.05, 0.1, 0.2, 0.4] {
      pane.stepSettle(at: time, after: .zero)
      let shown = try #require(pane.shownPart?.rect)
      #expect(MoveAsk.covers(shown, drawn: pane.placing.drawnShare, whole: pane.placing.stills.cover.whole != nil))
    }
  }

  @Test("a zoom out past what is drawn whose picture never comes springs after a moment all the same")
  func heldSpringStarts() async throws {
    kept[display.id] = KeptZoom(zoom: 2, middle: PaneZooming.centre)
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let crop = try #require(told.last?.region)
    let first = StreamStarted(generation: 1, display: display.id, width: 900, height: 600, region: crop)
    #expect(await pane.started(first))
    pane.map.clicked()
    #expect(pane.settleLink == nil)
    await clock.until(asleep: Motion.zoomOutHold)
    clock.advance(by: Motion.zoomOutHold)
    await eventually { pane.settleLink != nil }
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
  }

  @Test("a glide at the edge asks only where what shows leaves what is drawn, and again where it stops")
  func glideAsksOnce() async throws {
    let pane = pane()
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

  @Test("after the room grows to the screen, a pinch keeps the place under the pointer where it is")
  func pinchAnchorsAfterFullScreen() {
    let pane = pane()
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
