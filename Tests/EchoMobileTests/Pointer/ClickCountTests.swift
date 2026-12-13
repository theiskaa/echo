import CoreGraphics
import Testing

@testable import EchoMobile

struct ClickCountTests {
  private let primary: UInt8 = 0
  private let secondary: UInt8 = 1
  private let here = CGPoint(x: 100, y: 100)
  private let near = ClickCount.pointerReach

  @Test("a second click soon and near counts two, a third three, and each up counts as its down")
  func soonAndNear() {
    var clicks = ClickCount()
    #expect(clicks.press(primary, at: here, time: .zero, reach: near) == 1)
    #expect(clicks.release(primary) == 1)
    #expect(clicks.press(primary, at: CGPoint(x: 102, y: 103), time: .milliseconds(450), reach: near) == 2)
    #expect(clicks.release(primary) == 2)
    #expect(clicks.press(primary, at: CGPoint(x: 101, y: 103), time: .milliseconds(900), reach: near) == 3)
    #expect(clicks.release(primary) == 3)
  }

  @Test("a row is measured from its first click, so clicks creeping toward the next target start again at one")
  func fromFirst() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero, reach: near)
    #expect(clicks.press(primary, at: CGPoint(x: 103, y: 100), time: .milliseconds(200), reach: near) == 2)
    #expect(clicks.press(primary, at: CGPoint(x: 106, y: 100), time: .milliseconds(400), reach: near) == 1)
  }

  @Test("a click too late or too far starts again at one")
  func tooLateOrFar() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero, reach: near)
    #expect(clicks.press(primary, at: here, time: .milliseconds(501), reach: near) == 1)
    #expect(clicks.press(primary, at: CGPoint(x: 103, y: 103), time: .milliseconds(700), reach: near) == 1)
  }

  @Test("the right button counts on its own, and a click of another button starts the next again at one")
  func ownButton() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero, reach: near)
    #expect(clicks.press(secondary, at: here, time: .milliseconds(100), reach: near) == 1)
    #expect(clicks.release(primary) == 1)
    #expect(clicks.press(primary, at: here, time: .milliseconds(200), reach: near) == 1)
    #expect(clicks.press(primary, at: here, time: .milliseconds(300), reach: near) == 2)
  }

  @Test("a finger's taps may land farther apart than a pointer's clicks and still count together")
  func fingerReach() {
    var clicks = ClickCount()
    let tap = CGPoint(x: 112, y: 112)
    _ = clicks.press(primary, at: here, time: .zero, reach: ClickCount.fingerReach)
    #expect(clicks.press(primary, at: tap, time: .milliseconds(300), reach: ClickCount.fingerReach) == 2)
    var clicked = ClickCount()
    _ = clicked.press(primary, at: here, time: .zero, reach: near)
    #expect(clicked.press(primary, at: tap, time: .milliseconds(300), reach: near) == 1)
  }

  @Test("starting over makes the next press a single click, however soon and near")
  func startOver() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero, reach: ClickCount.fingerReach)
    clicks.reset()
    #expect(clicks.release(primary) == 1)
    #expect(clicks.press(primary, at: here, time: .milliseconds(100), reach: ClickCount.fingerReach) == 1)
  }
}
