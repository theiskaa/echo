import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct ArrowSlideTests {
  @Test("a flick up presses up once")
  func flick() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 1, height: -20)) == (nil, .up))
    #expect(joystick.slide(CGSize(width: 2, height: -30)) == (nil, nil))
    #expect(joystick.lift() == .up)
    #expect(joystick.lift() == nil)
  }

  @Test("a slide past 6 points that stays holds its direction")
  func holds() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 5, height: 0)) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 6.5, height: 1)) == (nil, .right))
    #expect(joystick.arrow == .right)
    #expect(joystick.slide(CGSize(width: 9, height: 20)) == (.right, .down))
  }

  @Test("sliding back to the middle lets it go")
  func backToTheMiddle() {
    var joystick = ArrowSlide()
    _ = joystick.slide(CGSize(width: -12, height: 0))
    #expect(joystick.slide(CGSize(width: -2, height: 1)) == (.left, nil))
    #expect(joystick.lift() == nil)
  }

  @Test("a finger resting at the reach holds its arrow rather than flickering")
  func restsAtTheReach() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 0, height: 6.1)) == (nil, .down))
    for height in [5.9, 6.1, 5.9, 3.5] {
      #expect(joystick.slide(CGSize(width: 0, height: height)) == (nil, nil))
    }
    #expect(joystick.slide(CGSize(width: 0, height: 2.5)) == (.down, nil))
  }

  @Test("a slide on a diagonal holds one arrow until the other way clearly leads")
  func diagonal() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 10, height: 10.1)) == (nil, .down))
    for (width, height) in [(10.1, 10.0), (10.0, 10.1), (13.0, 10.0)] {
      #expect(joystick.slide(CGSize(width: width, height: height)) == (nil, nil))
    }
    #expect(joystick.slide(CGSize(width: 15, height: 10)) == (.down, .right))
  }

  @Test("a touch that doesn't slide presses nothing")
  func stillTouch() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(.zero) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 4, height: -4)) == (nil, nil))
    #expect(joystick.lift() == nil)
  }

  @Test("the rim is reached at the knob's reach, after the slide that presses an arrow")
  func rim() {
    #expect(!ArrowSlide.atRim(CGSize(width: KeyRowLayout.knobReach - 0.1, height: 0)))
    #expect(ArrowSlide.atRim(CGSize(width: 0, height: KeyRowLayout.knobReach)))
  }
}
