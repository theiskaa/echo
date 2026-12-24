import EchoLink
import Testing

@testable import EchoFront

struct IntroductionLookTests {
  private static func rule(
    lookedHere: Bool = true,
    found: Bool = false,
    hasTailscale: Bool = false,
    last: NearbyLook.Browse? = .underWay(after: .milliseconds(20))
  ) -> IntroductionLook {
    IntroductionLook(
      onLastPage: true,
      inFront: true,
      visiting: false,
      looking: false,
      found: found,
      lookedHere: lookedHere,
      hasTailscale: hasTailscale,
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

  @Test("with a Mac found the looks stop, but for one more after coming back in front")
  func found() {
    #expect(Self.rule(found: true).wait == nil)
    #expect(Self.rule(lookedHere: false, found: true).wait == IntroductionLook.first)
  }

  @Test("with Local Network off the looks stop, but for one more after coming back in front")
  func refused() {
    #expect(Self.rule(last: .refused).wait == nil)
    #expect(Self.rule(lookedHere: false, last: .refused).wait == IntroductionLook.first)
  }

  @Test("on a Mac with Tailscale, Local Network off doesn't stop the looks, as each asks Tailscale too")
  func refusedWithTailscale() {
    #expect(Self.rule(hasTailscale: true, last: .refused).wait == IntroductionLook.again)
    #expect(Self.rule(found: true, hasTailscale: true, last: .refused).wait == nil)
  }
}
