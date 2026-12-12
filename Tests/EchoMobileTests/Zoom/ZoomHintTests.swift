import CoreGraphics
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

struct ZoomHintTests {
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

  @Test("the hint says Fit at Fit, Actual size at 100%, and otherwise how many times Fit it is, to a tenth")
  func figure() {
    #expect(words(0.27, fit: 0.27) == "Fit")
    #expect(words(1, fit: 0.27) == "Actual size")
    #expect(words(1.003, fit: 0.27) == "Actual size")
    #expect(words(0.54, fit: 0.27) == "2×")
    #expect(words(0.945, fit: 0.27) == "3.5×")
    #expect(words(0.6234, fit: 0.27) == "2.3×")
  }

  @Test("on a phone a zoom a person calls big never reads as under a hundred percent")
  func phoneZoomReadsAsTimesFit() {
    let fit: CGFloat = 0.25
    #expect(words(0.79, fit: fit) == "3.2×")
  }

  @Test("the times Fit are written as the person's region writes a tenth")
  func figureFollowsTheRegion() {
    #expect(words(0.945, fit: 0.27, in: Locale(identifier: "de_DE")) == "3,5×")
    #expect(words(0.54, fit: 0.27, in: Locale(identifier: "de_DE")) == "2×")
  }

  // The hint's words for a zoom, in a region that writes a tenth after a point unless another is given.
  private func words(_ value: CGFloat, fit: CGFloat, in locale: Locale = Locale(identifier: "en_US")) -> String {
    ZoomHint.figure(value, fit: fit, fitName: "Fit", actualName: "Actual size", locale: locale)
  }
}
