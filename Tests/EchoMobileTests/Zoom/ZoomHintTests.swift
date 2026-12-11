import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct ZoomHintTests {
  private let fitName = "Fit"

  @Test("a pinch shows the hint")
  func pinchShows() {
    var hint = ZoomHint()
    let shows = hint.moved(by: .hand, at: .seconds(5))
    #expect(shows)
    #expect(hint.shows(at: .seconds(5.5)))
  }

  @Test("a caret's move doesn't show the hint, nor keep it")
  func caretDoesNot() {
    var hint = ZoomHint()
    let shows = hint.moved(by: .typing, at: .seconds(5))
    #expect(!shows)
    _ = hint.moved(by: .hand, at: .seconds(6))
    _ = hint.moved(by: .typing, at: .seconds(6.9))
    #expect(!hint.shows(at: .seconds(7.1)))
  }

  @Test("it goes a second after the last change by hand, however many came before")
  func goesAfterTheLast() {
    var hint = ZoomHint()
    for step in 0..<20 {
      _ = hint.moved(by: .hand, at: .milliseconds(1000 + step * 100))
    }
    let last = Duration.milliseconds(2900)
    #expect(hint.shows(at: last + Motion.zoomHintHold - .milliseconds(1)))
    #expect(!hint.shows(at: last + Motion.zoomHintHold))
    #expect(hint.goes(after: last + .milliseconds(400)) == Motion.zoomHintHold - .milliseconds(400))
  }

  @Test("past Fit the outline shows the part that shows, in the display's shape")
  func outlineShowsThePart() {
    let outline = ZoomHint.outline(CGSize(width: 2880, height: 1800))
    #expect(outline.width == ZoomHintLook.outline)
    #expect(abs(outline.height - ZoomHintLook.outline * 0.625) < 0.0001)
    let part = ZoomHint.part(CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.5), in: outline)
    #expect(
      part == CGRect(x: outline.width / 4, y: outline.height / 2, width: outline.width / 2, height: outline.height / 2)
    )
    #expect(ZoomHint.showsOutline(zoomed: true, largeText: false))
    #expect(!ZoomHint.showsOutline(zoomed: false, largeText: false))
  }

  @Test("at the accessibility text sizes only the figure shows")
  func largeTextFigureOnly() {
    #expect(!ZoomHint.showsOutline(zoomed: true, largeText: true))
  }

  @Test("the figure says Fit at Fit and whole percents past it")
  func figure() {
    #expect(ZoomHint.figure(0.27, fit: 0.27, fitName: fitName) == fitName)
    #expect(ZoomHint.figure(1, fit: 0.27, fitName: fitName) == "100%")
    #expect(ZoomHint.figure(0.6234, fit: 0.27, fitName: fitName) == "62%")
    #expect(ZoomHint.figure(2, fit: 0.27, fitName: fitName) == "200%")
  }
}
