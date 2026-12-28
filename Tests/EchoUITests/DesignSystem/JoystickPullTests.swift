import CoreGraphics
import Testing

@testable import EchoUI

struct JoystickPullTests {
  // The joystick with a finger slid 80 pt right on it, a point at a time.
  private var farRight: JoystickPull {
    var pull = JoystickPull()
    for width in 0...80 {
      _ = pull.pull(CGSize(width: width, height: 0))
    }
    return pull
  }

  @Test("a finger inside the rim is as far from the middle as from where it landed")
  func still() {
    var pull = JoystickPull()
    for slide in [CGSize(width: 10, height: -20), CGSize(width: -3, height: 4)] {
      #expect(pull.pull(slide) == slide)
    }
  }

  @Test("after a long slide the finger is back at the middle, or clearly up, as soon as after a short one")
  func turnsFromAnywhere() {
    var back = farRight
    let returned = back.pull(CGSize(width: 80 - JoystickPull.reach, height: 0))
    #expect(hypot(returned.width, returned.height) < 0.001)
    var turning = farRight
    var last = CGSize.zero
    for height in 0...35 {
      last = turning.pull(CGSize(width: 80, height: -height))
    }
    #expect(-last.height > last.width + 6)
  }

  @Test("a finger past the rim stays past it, however it goes round")
  func staysAtTheRim() {
    var pull = JoystickPull()
    for step in 0...360 {
      let turn = CGFloat(step) * .pi / 180
      let held = pull.pull(CGSize(width: cos(turn) * 70, height: sin(turn) * 70))
      #expect(hypot(held.width, held.height) >= KeyRowLayout.stickReach)
    }
  }
}
