import Foundation
import Testing

@testable import EchoMobile

struct ReturnRuleTests {
  private let start = ContinuousClock.now

  @Test("back within two minutes resumes the paused visit")
  func backSoon() {
    var rule = ReturnRule()
    #expect(rule.back(at: start) == nil)
    rule.left(at: start)
    #expect(rule.back(at: start + .seconds(120)) == .resume)
    #expect(rule.back(at: start + .seconds(121)) == nil)
  }

  @Test("back later shows the Mac's page")
  func backLater() {
    var rule = ReturnRule()
    rule.left(at: start)
    rule.left(at: start + .seconds(100))
    #expect(rule.back(at: start + .seconds(121)) == .end)
  }

  @Test("a restored scene dials only within two minutes of leaving")
  func restored() {
    let left = Date(timeIntervalSinceReferenceDate: 800_000_000)
    #expect(ReturnRule.dials(leftAt: left, now: left.addingTimeInterval(120)))
    #expect(!ReturnRule.dials(leftAt: left, now: left.addingTimeInterval(121)))
    #expect(!ReturnRule.dials(leftAt: left, now: left.addingTimeInterval(-1)))
  }

  @Test("sixty seconds inactive leaves as the background does")
  func inactive() {
    #expect(ReturnRule.inactiveLimit == .seconds(60))
    var rule = ReturnRule()
    let leaves = start + ReturnRule.inactiveLimit
    rule.left(at: leaves)
    #expect(rule.back(at: leaves + .seconds(120)) == .resume)
    rule.left(at: leaves)
    #expect(rule.back(at: leaves + .seconds(121)) == .end)
  }
}
