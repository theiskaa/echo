import SwiftUI
import Testing

@testable import EchoUI

struct MotionIntroductionTests {
  @Test("nothing in the introduction bounces")
  func neverBounces() {
    let spring = Motion.introductionSpring
    #expect(spring.bounce == 0)
    let places = stride(from: 0, through: spring.duration * 4, by: 1 / 120)
      .map { spring.value(target: 1, time: $0) }
    #expect(places.allSatisfy { $0 <= 1 })
    #expect(places == places.sorted())
  }

  @Test("what leaves has faded before what arrives has settled")
  func leavesFirst() {
    // The middle is the last of a page's parts to go, and the title the first to come.
    #expect(Motion.introductionMiddle + Motion.introductionFades < Motion.introductionSpring.duration)
    #expect(Motion.introductionLine < Motion.introductionMiddle)
  }

  @Test("with Reduce Motion nothing moves to its new place, and is there at once")
  func reduceMotion() {
    #expect(Motion.introductionMove(still: true, after: Motion.introductionMiddle) == nil)
  }
}
