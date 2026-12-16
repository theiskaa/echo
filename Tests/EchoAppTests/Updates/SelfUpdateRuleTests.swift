import Testing

@testable import EchoApp

struct SelfUpdateRuleTests {
  struct Case: Sendable, CustomTestStringConvertible {
    var sharing = true
    var sessionsIdle = true
    var verified = true
    var automatic = true
    var untouchedFor = SelfUpdateRule.untouched
    let answer: SelfUpdateRule.Answer
    let testDescription: String
  }

  static let cases = [
    Case(answer: .install, testDescription: "every condition holds"),
    Case(untouchedFor: SelfUpdateRule.untouched * 3, answer: .install, testDescription: "untouched for longer"),
    Case(
      untouchedFor: SelfUpdateRule.untouched - .seconds(180),
      answer: .after(.seconds(180)),
      testDescription: "touched a little while ago"
    ),
    Case(untouchedFor: .zero, answer: .after(SelfUpdateRule.untouched), testDescription: "touched just now"),
    Case(sharing: false, answer: .no, testDescription: "not shared"),
    Case(sessionsIdle: false, answer: .no, testDescription: "a visit under way or about to begin"),
    Case(verified: false, answer: .no, testDescription: "not downloaded and verified"),
    Case(automatic: false, answer: .no, testDescription: "automatic updates turned off"),
  ]

  @Test("an update installs by itself only on a shared, idle, untouched Mac, with a verified copy", arguments: cases)
  func answers(_ given: Case) {
    let answer = SelfUpdateRule.answer(
      sharing: given.sharing,
      sessionsIdle: given.sessionsIdle,
      verified: given.verified,
      automatic: given.automatic,
      untouchedFor: given.untouchedFor
    )
    #expect(answer == given.answer)
  }
}
