import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct ArrowPadTests {
  @Test("a flick up presses up once")
  func flick() {
    var pad = ArrowPad()
    #expect(pad.slide(CGSize(width: 1, height: -20)) == (nil, .up))
    #expect(pad.slide(CGSize(width: 2, height: -30)) == (nil, nil))
    #expect(pad.lift() == .up)
    #expect(pad.lift() == nil)
  }

  @Test("a slide past 8 points that stays holds its direction")
  func holds() {
    var pad = ArrowPad()
    #expect(pad.slide(CGSize(width: 5, height: 0)) == (nil, nil))
    #expect(pad.slide(CGSize(width: 9, height: 2)) == (nil, .right))
    #expect(pad.arrow == .right)
    #expect(pad.slide(CGSize(width: 9, height: 20)) == (.right, .down))
  }

  @Test("sliding back to the middle lets it go")
  func backToTheMiddle() {
    var pad = ArrowPad()
    _ = pad.slide(CGSize(width: -12, height: 0))
    #expect(pad.slide(CGSize(width: -3, height: 1)) == (.left, nil))
    #expect(pad.lift() == nil)
  }

  @Test("a finger resting at the reach holds its arrow rather than flickering")
  func restsAtTheReach() {
    var pad = ArrowPad()
    #expect(pad.slide(CGSize(width: 0, height: 8.1)) == (nil, .down))
    for height in [7.9, 8.1, 7.9, 5.0] {
      #expect(pad.slide(CGSize(width: 0, height: height)) == (nil, nil))
    }
    #expect(pad.slide(CGSize(width: 0, height: 3)) == (.down, nil))
  }

  @Test("a slide on a diagonal holds one arrow until the other way clearly leads")
  func diagonal() {
    var pad = ArrowPad()
    #expect(pad.slide(CGSize(width: 10, height: 10.1)) == (nil, .down))
    for (width, height) in [(10.1, 10.0), (10.0, 10.1), (13.0, 10.0)] {
      #expect(pad.slide(CGSize(width: width, height: height)) == (nil, nil))
    }
    #expect(pad.slide(CGSize(width: 15, height: 10)) == (.down, .right))
  }

  @Test("a touch that doesn't slide presses nothing")
  func stillTouch() {
    var pad = ArrowPad()
    #expect(pad.slide(.zero) == (nil, nil))
    #expect(pad.slide(CGSize(width: 4, height: -4)) == (nil, nil))
    #expect(pad.lift() == nil)
  }
}
