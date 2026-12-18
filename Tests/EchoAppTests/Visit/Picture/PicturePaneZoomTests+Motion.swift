import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoUI

/// How the Mac's picture shows a zoom under way: as a transform of the picture as laid out, laid out afresh only as
/// it rests, and with clicks landing where it shows.
extension PicturePaneZoomTests {
  // Where `point` of what shows, from its top left, stands in the picture's view as laid out, through what a zoom
  // under way shows; the clip view's bounds say where the view is scrolled.
  private func laidOut(_ point: CGPoint, in pane: PicturePane) -> CGPoint {
    let clip = pane.scroller.contentView.bounds
    return CGPoint(x: clip.minX + point.x, y: clip.maxY - point.y)
      .applying(pane.picture.shown.inverted())
  }

  @Test(
    "a pinch moves the picture as a transform of it as laid out, the place under the pointer still, laid out at rest"
  )
  func pinchTransforms() {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.show(scale: .actual)
    let frame = pane.picture.frame
    let point = CGPoint(x: 300, y: 200)
    let under = laidOut(point, in: pane)
    pane.layoutSubtreeIfNeeded()
    pane.beginPinch(at: point, time: 0)
    for step in 1...4 {
      pane.movePinch(0.1, time: TimeInterval(step) / 100)
      #expect(pane.picture.frame == frame)
      #expect(!pane.picture.needsLayout)
      #expect(!pane.picture.shown.isIdentity)
      let shows = laidOut(point, in: pane)
      #expect(abs(shows.x - under.x) < 0.5)
      #expect(abs(shows.y - under.y) < 0.5)
    }
    let shown = pane.shownSize.width
    pane.endPinch(time: 1)
    #expect(pane.picture.shown.isIdentity)
    #expect(abs(pane.picture.frame.width - shown) < 1)
  }

  @Test("a click while a pinch shows the picture larger lands where the picture shows, not where it is laid out")
  func clickDuringPinch() throws {
    let window = KeyWindow()
    let pane = pane(in: window)
    defer { pane.end() }
    pane.apply(PreviewStates.controlling)
    try #require(pane.picture.isTakingInput)
    pane.beginPinch(at: CGPoint(x: 300, y: 200), time: 0)
    pane.movePinch(0.5, time: 0.01)
    let point = CGPoint(x: 700, y: 450)
    let expected = share(under: point, in: pane)
    let clip = pane.scroller.contentView.bounds
    let location = pane.picture.convert(CGPoint(x: clip.minX + point.x, y: clip.maxY - point.y), to: nil)
    let press = try #require(
      NSEvent.mouseEvent(
        with: .leftMouseDown,
        location: location,
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: .zero,
        clickCount: 1,
        pressure: 1
      )
    )
    let from = sent.all.count
    pane.picture.mouseDown(with: press)
    let clicks = sent.all
      .dropFirst(from)
      .compactMap { message -> Click? in
        if case .click(let click) = message { click } else { nil }
      }
    let click = try #require(clicks.first)
    #expect(abs(CGFloat(Pointer.share(click.x)) - expected.x) < 0.002)
    #expect(abs(CGFloat(Pointer.share(click.y)) - expected.y) < 0.002)
  }

  @Test("a zoom moved again and again keeps one wait for its hint, which goes a moment after the last move")
  func oneHintWait() async throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 0)
    pane.movePinch(0.1, time: 0.01)
    let wait = try #require(pane.hintTimer)
    await clock.until(asleep: ZoomHint.hold)
    clock.advance(by: ZoomHint.hold / 2)
    pane.movePinch(0.1, time: 0.02)
    try #require(pane.hintTimer == wait)
    clock.advance(by: ZoomHint.hold / 2)
    await wait.value
    #expect(pane.hint.shows)
    let rest = try #require(pane.hintTimer)
    await clock.until(asleep: ZoomHint.hold / 2)
    clock.advance(by: ZoomHint.hold / 2)
    await rest.value
    #expect(!pane.hint.shows)
  }
}
