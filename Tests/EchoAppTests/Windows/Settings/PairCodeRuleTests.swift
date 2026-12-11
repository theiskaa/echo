import Testing

@testable import EchoApp

@MainActor
struct PairCodeRuleTests {
  private func next(
    leftOut: Bool = true,
    sharing: Bool = true,
    asking: Bool = false,
    stopped: Bool = false,
    shown: Int = 1,
    due: Bool = true
  ) -> PairCodeRule.Step {
    PairCodeRule.next(leftOut: leftOut, sharing: sharing, asking: asking, stopped: stopped, shown: shown, due: due)
  }

  @Test("a new code is asked for every 30 seconds: once the one showing has been up its time, and not before")
  func everyHalfMinute() {
    #expect(PairCodeRule.every == .seconds(30))
    #expect(next(due: true) == .show)
    #expect(next(due: false) == .keep)
    #expect(next(shown: 0, due: true) == .show)
  }

  @Test("the sheet stops after five minutes of codes, and shows none until the person asks again")
  func stopsAfterFiveMinutes() {
    #expect(PairCodeRule.every * PairCodeRule.most == .seconds(300))
    #expect(next(shown: PairCodeRule.most - 1) == .show)
    #expect(next(shown: PairCodeRule.most) == .stop)
    #expect(next(stopped: true, shown: PairCodeRule.most) == .keep)
    #expect(next(stopped: false, shown: 0) == .show)
  }

  @Test("no code is asked for, and the one showing goes, while a device that scanned waits for Allow")
  func noneWhileAsking() {
    #expect(next(asking: true, due: true) == .hide)
    #expect(next(asking: true, due: false) == .hide)
  }

  @Test("the code shows only once the sheet is left out of the picture this Mac shares, and only while it is shared")
  func onlyLeftOut() {
    #expect(next(leftOut: false, shown: 0, due: true) == .hide)
    #expect(next(leftOut: false, due: false) == .hide)
    #expect(next(sharing: false, due: true) == .hide)
  }
}
