import CoreGraphics
import Testing

@testable import EchoMobile
@testable import EchoUI

struct ArrowSlideTests {
  @Test("a flick up presses up once")
  func flick() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 1, height: -20)) == (nil, .up))
    #expect(joystick.slide(CGSize(width: 2, height: -30)) == (nil, nil))
    #expect(joystick.lift() == .up)
    #expect(joystick.lift() == nil)
  }

  @Test("a slide past 12 points that stays holds its direction")
  func holds() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 11, height: 0)) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 12.5, height: 1)) == (nil, .right))
    #expect(joystick.arrow == .right)
    #expect(joystick.slide(CGSize(width: 9, height: 20)) == (.right, .down))
  }

  @Test("sliding back to the middle lets it go")
  func backToTheMiddle() {
    var joystick = ArrowSlide()
    _ = joystick.slide(CGSize(width: -14, height: 0))
    #expect(joystick.slide(CGSize(width: -5, height: 1)) == (.left, nil))
    #expect(joystick.lift() == nil)
  }

  @Test("a finger resting at the reach holds its arrow rather than flickering")
  func restsAtTheReach() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 0, height: 12.1)) == (nil, .down))
    for height in [11.9, 12.1, 11.9, 6.5] {
      #expect(joystick.slide(CGSize(width: 0, height: height)) == (nil, nil))
    }
    #expect(joystick.slide(CGSize(width: 0, height: 5.5)) == (.down, nil))
  }

  @Test("a slide near a diagonal presses nothing until one way leads, then the arrow that way")
  func waitsForTheWay() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 10, height: 9)) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 12, height: 13)) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 12, height: 18)) == (nil, .down))
  }

  @Test("a slide along a diagonal presses one arrow at the rim, and holds it until the other way clearly leads")
  func diagonal() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(CGSize(width: 18, height: 18.1)) == (nil, .down))
    for (width, height) in [(18.1, 18.0), (18.0, 18.1), (23.0, 18.0)] {
      #expect(joystick.slide(CGSize(width: width, height: height)) == (nil, nil))
    }
    #expect(joystick.slide(CGSize(width: 25, height: 18)) == (.down, .right))
  }

  @Test("a finger far out lets its arrow go a little way back, and presses the opposite one a slide past that")
  func farOut() {
    var pull = JoystickPull()
    var joystick = ArrowSlide()
    #expect(joystick.slide(pull.pull(CGSize(width: 60, height: 0))) == (nil, .right))
    let middle = 60 - JoystickPull.reach
    #expect(joystick.slide(pull.pull(CGSize(width: middle + 7, height: 0))) == (nil, nil))
    #expect(joystick.slide(pull.pull(CGSize(width: middle + 5, height: 0))) == (.right, nil))
    #expect(joystick.slide(pull.pull(CGSize(width: middle - 11, height: 0))) == (nil, nil))
    #expect(joystick.slide(pull.pull(CGSize(width: middle - 13, height: 0))) == (nil, .left))
  }

  @Test("a touch that doesn't slide presses nothing")
  func stillTouch() {
    var joystick = ArrowSlide()
    #expect(joystick.slide(.zero) == (nil, nil))
    #expect(joystick.slide(CGSize(width: 8, height: -8)) == (nil, nil))
    #expect(joystick.lift() == nil)
  }
}
