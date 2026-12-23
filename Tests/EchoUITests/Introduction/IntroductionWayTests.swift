import Testing

@testable import EchoUI

struct IntroductionWayTests {
  private static let steps = [IntroductionStep.welcome, .use, .add]

  private static func stop(_ step: IntroductionStep, isPairing: Bool = false) -> IntroductionWay.Stop {
    IntroductionWay.Stop(step: step, isPairing: isPairing)
  }

  @Test("a later page goes on and an earlier one back, and once there each still says how it came")
  func onAndBack() {
    var way = IntroductionWay(at: Self.stop(.use))
    #expect(way.isForward(to: Self.stop(.add), in: Self.steps))
    #expect(!way.isForward(to: Self.stop(.welcome), in: Self.steps))
    way.go(to: Self.stop(.welcome))
    #expect(!way.isForward(to: Self.stop(.welcome), in: Self.steps))
    way.go(to: Self.stop(.use))
    #expect(way.isForward(to: Self.stop(.use), in: Self.steps))
  }

  @Test("pairing comes in over the page it began on, and leaves the other way")
  func pairing() {
    var way = IntroductionWay(at: Self.stop(.add))
    #expect(way.isForward(to: Self.stop(.add, isPairing: true), in: Self.steps))
    way.go(to: Self.stop(.add, isPairing: true))
    #expect(!way.isForward(to: Self.stop(.add), in: Self.steps))
  }
}
