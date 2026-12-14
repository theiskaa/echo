import Foundation
import SwiftUI
import Testing

@testable import EchoUI

struct MotionKeyboardTests {
  // What is left of a spring with no bounce's travel `elapsed` seconds in, with this response.
  private func left(after elapsed: Double, response: Double) -> Double {
    let pace = 2 * Double.pi / response * elapsed
    return (1 + pace) * exp(-pace)
  }

  @Test("the keyboard's own spring has a thousandth of its travel left as the duration the keyboard tells ends")
  func springEndsWithTheKeyboard() {
    for duration in [0.25, 0.3833, 0.5] {
      let response = Motion.keyboardResponse(duration)
      #expect(abs(left(after: duration, response: response) - 0.001) < 0.0002)
      #expect(left(after: duration * 0.7, response: response) > 0.001)
    }
  }

  @Test("a keyboard change with no duration is taken at once")
  func noDurationAtOnce() {
    #expect(Motion.keyboard(duration: .zero, curve: 7) == nil)
    #expect(Motion.keyboard(duration: -1, curve: 0) == nil)
  }

  @Test("the curves UIKit names are taken as they are, over the keyboard's duration")
  func namedCurves() {
    #expect(Motion.keyboard(duration: 0.25, curve: 0) == .easeInOut(duration: 0.25))
    #expect(Motion.keyboard(duration: 0.25, curve: 1) == .easeIn(duration: 0.25))
    #expect(Motion.keyboard(duration: 0.25, curve: 2) == .easeOut(duration: 0.25))
    #expect(Motion.keyboard(duration: 0.25, curve: 3) == .linear(duration: 0.25))
  }

  @Test("the keyboard's own curve is a spring with no bounce")
  func ownCurveIsASpring() {
    let duration = 0.3833
    let spring = Animation.spring(duration: Motion.keyboardResponse(duration), bounce: .zero)
    #expect(Motion.keyboard(duration: duration, curve: 7) == spring)
  }
}
