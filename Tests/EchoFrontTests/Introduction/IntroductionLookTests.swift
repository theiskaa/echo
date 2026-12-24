import EchoLink
import Testing

@testable import EchoFront

struct IntroductionLookTests {
  private static func rule(
    lookedHere: Bool = true,
    found: Bool = false,
    last: NearbyLook.Browse? = .underWay(after: .milliseconds(20))
  ) -> IntroductionLook {
    IntroductionLook(
      onLastPage: true,
      inFront: true,
      visiting: false,
      looking: false,
      found: found,
      lookedHere: lookedHere,
      last: last
    )
  }

  @Test("the first look comes 0.45 s after the page, so the page is read before the system asks")
  func first() {
    #expect(Self.rule(lookedHere: false, last: nil).wait == .milliseconds(450))
  }

  @Test("with no Mac found it looks again 3 s after each look")
  func again() {
    #expect(Self.rule().wait == .seconds(3))
  }

  @Test("nothing looks off the last page, behind an app or a sheet, during a visit or while a look is under way")
  func holds() {
    var rule = Self.rule()
    rule.onLastPage = false
    #expect(rule.wait == nil)
    rule = Self.rule()
    rule.inFront = false
    #expect(rule.wait == nil)
    rule = Self.rule()
    rule.isCovered = true
    #expect(rule.wait == nil)
    rule = Self.rule()
    rule.visiting = true
    #expect(rule.wait == nil)
    rule = Self.rule()
    rule.looking = true
    #expect(rule.wait == nil)
  }

  @Test("a look held by the Local Network question is followed by another at once")
  func held() {
    #expect(Self.rule(last: .held).wait == IntroductionLook.first)
  }

  @Test("a launch's first look is held no longer than 4 s, but as long as the system's question has the front")
  func heldFirst() {
    var rule = Self.rule(last: nil)
    rule.looking = true
    rule.mayBeHeld = true
    #expect(rule.wait == .seconds(4))
    rule.inFront = false
    #expect(rule.wait == nil)
  }

  @Test("with a Mac found the looks stop, but for one more after coming back in front")
  func found() {
    #expect(Self.rule(found: true).wait == nil)
    #expect(Self.rule(lookedHere: false, found: true).wait == IntroductionLook.first)
  }

  @Test("with Local Network off it goes on looking, so once that is turned on beside Echo the page says so")
  func refused() {
    #expect(Self.rule(last: .refused).wait == IntroductionLook.again)
  }
}
