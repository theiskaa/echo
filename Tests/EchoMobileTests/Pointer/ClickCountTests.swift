import CoreGraphics
import Testing

@testable import EchoMobile

struct ClickCountTests {
  private let primary: UInt8 = 0
  private let secondary: UInt8 = 1
  private let here = CGPoint(x: 100, y: 100)

  @Test("a second click soon and near counts two, a third three, and each up counts as its down")
  func soonAndNear() {
    var clicks = ClickCount()
    #expect(clicks.press(primary, at: here, time: .zero) == 1)
    #expect(clicks.release(primary) == 1)
    #expect(clicks.press(primary, at: CGPoint(x: 102, y: 103), time: .milliseconds(450)) == 2)
    #expect(clicks.release(primary) == 2)
    #expect(clicks.press(primary, at: CGPoint(x: 104, y: 103), time: .milliseconds(900)) == 3)
    #expect(clicks.release(primary) == 3)
  }

  @Test("a click too late or too far starts again at one")
  func tooLateOrFar() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero)
    #expect(clicks.press(primary, at: here, time: .milliseconds(501)) == 1)
    #expect(clicks.press(primary, at: CGPoint(x: 103, y: 103), time: .milliseconds(700)) == 1)
  }

  @Test("the right button counts on its own, and a click of another button starts the next again at one")
  func ownButton() {
    var clicks = ClickCount()
    _ = clicks.press(primary, at: here, time: .zero)
    #expect(clicks.press(secondary, at: here, time: .milliseconds(100)) == 1)
    #expect(clicks.release(primary) == 1)
    #expect(clicks.press(primary, at: here, time: .milliseconds(200)) == 1)
    #expect(clicks.press(primary, at: here, time: .milliseconds(300)) == 2)
  }
}
