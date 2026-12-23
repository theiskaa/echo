import Testing

@testable import EchoUI

struct IntroductionWayTests {
  private static func stop(_ step: IntroductionStep, isPairing: Bool = false) -> IntroductionWay.Stop {
    IntroductionWay.Stop(step: step, isPairing: isPairing)
  }

  private static func way(at stop: IntroductionWay.Stop) -> IntroductionWay {
    IntroductionWay(at: stop, in: [.welcome, .use, .add])
  }

  @Test("a page stands ahead of one before it and behind one after it, both as it comes and as it goes")
  func sides() {
    let (first, second) = (Self.stop(.welcome), Self.stop(.use))
    let on = Self.way(at: first)
      .gone(to: second)
    #expect(on.isAhead(second) && !on.isAhead(first))
    let back = on.gone(to: first)
    #expect(back.isAhead(second) && !back.isAhead(first))
  }

  @Test("a page still leaving as the person turns round keeps its side")
  func turnsRound() {
    let (first, second, third) = (Self.stop(.welcome), Self.stop(.use), Self.stop(.add))
    let on = Self.way(at: first)
      .gone(to: second)
      .gone(to: third)
    #expect(!on.isAhead(first) && !on.isAhead(second) && on.isAhead(third))
    let back = on.gone(to: second)
    #expect(!back.isAhead(first) && !back.isAhead(second) && back.isAhead(third))
  }

  @Test("a message that changes nothing about where the person is leaves the way as it was")
  func stays() {
    let way = Self.way(at: Self.stop(.welcome))
      .gone(to: Self.stop(.use))
    #expect(way.gone(to: Self.stop(.use)) == way)
  }

  @Test("pairing comes in over the page it began on, and leaves the other way")
  func pairing() {
    let (page, pairing) = (Self.stop(.add), Self.stop(.add, isPairing: true))
    let on = Self.way(at: page)
      .gone(to: pairing)
    #expect(on.isAhead(pairing) && !on.isAhead(page))
    let back = on.gone(to: page)
    #expect(back.isAhead(pairing) && !back.isAhead(page))
  }
}
