import CoreGraphics
import Testing

@testable import EchoMobile

struct CanvasRefitTests {
  @Test("the picture's view laid out at its new size is drawn at the size it showed, its top left where it was")
  func startsWhereItShowed() {
    let size = CGSize(width: 1050, height: 656)
    let start = CanvasRefit.start(shown: CGSize(width: 1136, height: 710), size: size)
    let laid = CGRect(origin: .zero, size: size)
    let drawn = laid.applying(start.transform)
    #expect(abs(drawn.width - 1136) < 0.001)
    #expect(abs(drawn.height - 710) < 0.001)
    #expect(start.center == CGPoint(x: 568, y: 355))
    #expect(start.center.x - drawn.width / 2 == 0)
    #expect(start.center.y - drawn.height / 2 == 0)
  }

  @Test("at rest the picture's view stands at its own size at its scroll view's top left, unscaled")
  func rests() {
    let rest = CanvasRefit.rest(CGSize(width: 1050, height: 656))
    #expect(rest.center == CGPoint(x: 525, y: 328))
    #expect(rest.transform == .identity)
  }

  @Test("a view with no size yet, or none shown, starts at rest")
  func emptyStartsAtRest() {
    let size = CGSize(width: 1050, height: 656)
    let unshown = CanvasRefit.start(shown: .zero, size: size)
    let unsized = CanvasRefit.start(shown: size, size: .zero)
    #expect(unshown.transform == .identity)
    #expect(unsized.transform == .identity)
    #expect(unshown.center == CanvasRefit.rest(size).center)
  }
}
