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

  @Test("asked for from the panel or the row, a sheet already up stays as it is: no new code, and its count goes on")
  func askedWhileUp() {
    let showing = PairCodeSession(leftOut: true, shown: 3)
    #expect(PairCodeRule.ask(showing, fromSheet: false) == .nothing)
    #expect(PairCodeRule.ask(showing, fromSheet: true) == .nothing)
    #expect(PairCodeRule.ask(PairCodeSession(leftOut: true, stopped: true), fromSheet: false) == .nothing)
    #expect(PairCodeRule.ask(nil, fromSheet: false) == .open)
  }

  @Test("the sheet's own button starts it over once it stopped or couldn't show a code")
  func startsOver() {
    #expect(PairCodeRule.ask(PairCodeSession(leftOut: true, stopped: true), fromSheet: true) == .again)
    #expect(PairCodeRule.ask(PairCodeSession(trouble: .inPicture), fromSheet: true) == .again)
  }

  @Test("asked for while the last sheet still goes away, the sheet opens only once that one has ended")
  func afterTheLast() {
    var going = PairCodeSession(leftOut: true)
    going.isShown = false
    #expect(PairCodeRule.ask(going, fromSheet: false) == .openOnceGone)
    #expect(PairCodeRule.ask(going, fromSheet: true) == .openOnceGone)
  }

  @Test("a code draws only in the sheet whose own window was left out, never in one that came up after it")
  func drawsInItsOwnWindow() {
    #expect(PairCodeRule.mayDraw(leftOut: 42, attached: 42))
    #expect(!PairCodeRule.mayDraw(leftOut: 42, attached: 43))
    #expect(!PairCodeRule.mayDraw(leftOut: 42, attached: nil))
    #expect(!PairCodeRule.mayDraw(leftOut: nil, attached: nil))
    #expect(!PairCodeRule.mayDraw(leftOut: nil, attached: 42))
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
