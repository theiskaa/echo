import Testing

@testable import EchoUI

struct IntroductionWayTests {
  private static func stop(_ place: Int, isPairing: Bool = false) -> IntroductionWay.Stop {
    IntroductionWay.Stop(place: place, isPairing: isPairing)
  }

  @Test("a page stands ahead of one before it and behind one after it, both as it comes and as it goes")
  func sides() {
    let (first, second) = (Self.stop(0), Self.stop(1))
    let on = IntroductionWay(at: first)
      .gone(to: second)
    #expect(on.isAhead(second) && !on.isAhead(first))
    let back = on.gone(to: first)
    #expect(back.isAhead(second) && !back.isAhead(first))
  }

  @Test("a page still leaving as the person turns round keeps its side")
  func turnsRound() {
    let (first, second, third) = (Self.stop(0), Self.stop(1), Self.stop(2))
    let on = IntroductionWay(at: first)
      .gone(to: second)
      .gone(to: third)
    #expect(!on.isAhead(first) && !on.isAhead(second) && on.isAhead(third))
    let back = on.gone(to: second)
    #expect(!back.isAhead(first) && !back.isAhead(second) && back.isAhead(third))
  }

  @Test("a message that changes nothing about where the person is leaves the way as it was")
  func stays() {
    let way = IntroductionWay(at: Self.stop(0))
      .gone(to: Self.stop(1))
    #expect(way.gone(to: Self.stop(1)) == way)
  }

  @Test("pairing comes in over the page it began on, and leaves the other way")
  func pairing() {
    let (page, pairing) = (Self.stop(2), Self.stop(2, isPairing: true))
    let on = IntroductionWay(at: page)
      .gone(to: pairing)
    #expect(on.isAhead(pairing) && !on.isAhead(page))
    let back = on.gone(to: page)
    #expect(back.isAhead(pairing) && !back.isAhead(page))
  }

  @Test("the mark moves only to and from the welcome, so only there do a page's words wait for it")
  func mark() {
    let (welcome, page, next) = (Self.stop(0), Self.stop(1), Self.stop(2))
    let on = IntroductionWay(at: welcome)
      .gone(to: page)
    #expect(!IntroductionWay(at: welcome).movesMark)
    #expect(on.movesMark && on.gone(to: welcome).movesMark)
    #expect(!on.gone(to: next).movesMark)
    #expect(!on.gone(to: Self.stop(1, isPairing: true)).movesMark)
  }
}
