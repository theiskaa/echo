import CoreGraphics
import Testing

@testable import EchoMobile

struct TwoFingerRuleTests {
  @Test("fingers that spread before they move are a pinch, and scroll nothing however far they then travel")
  func spreadFirst() {
    var rule = TwoFingerRule()
    #expect(rule.moved(CGPoint(x: 3, y: 4)) == nil)
    #expect(rule.pinched(1.12) == .pinch)
    #expect(rule.moved(CGPoint(x: 0, y: 200)) == .pinch)
  }

  @Test("fingers that move together are a scroll, and a later spread doesn't switch the scale")
  func travelFirst() {
    var rule = TwoFingerRule()
    #expect(rule.pinched(1.05) == nil)
    #expect(rule.moved(CGPoint(x: 6, y: -8)) == .scroll)
    #expect(rule.pinched(1.6) == .scroll)
  }

  @Test("the rule decides again after the fingers lift")
  func lifts() {
    var rule = TwoFingerRule()
    _ = rule.moved(CGPoint(x: 0, y: 20))
    rule.lifted()
    #expect(rule.kind == nil)
    #expect(rule.pinched(0.85) == .pinch)
  }
}
