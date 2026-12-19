import Testing

@testable import EchoViewer

struct AwakeRuleTests {
  @Test("a quiet time given takes the screen rule's own time's place, and none given keeps it")
  func screenTakesQuiet() {
    let rule = AwakeRule.screen(quietAfter: .seconds(300))
    #expect(rule.quiet(after: .seconds(120)) == .screen(quietAfter: .seconds(120)))
    #expect(rule.quiet(after: nil) == rule)
  }

  @Test("the activities' rule ignores a quiet time, as they keep the display awake whatever the picture does")
  func activitiesIgnoreQuiet() {
    #expect(AwakeRule.activities.quiet(after: .seconds(2)) == .activities)
    #expect(AwakeRule.activities.quiet(after: nil) == .activities)
  }
}
