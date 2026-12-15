import Testing

@testable import EchoFront

/// When the device lets go of the other Mac, decided in one place for every front end.
struct LetGoRuleTests {
  @Test("stopping holding the Mac lets go once, however many losses come together")
  func onceForLosses() {
    var rule = LetGoRule()
    _ = rule.hold(true)
    let first = rule.hold(false)
    let second = rule.hold(false)
    let ending = rule.ending()
    #expect(first)
    #expect(!second)
    #expect(!ending)
  }

  @Test("holding the Mac again lets go again as it stops, with nothing sent between")
  func rearmsOnRegain() {
    var rule = LetGoRule()
    _ = rule.hold(true)
    let first = rule.hold(false)
    rule.wentOut()
    _ = rule.hold(true)
    let again = rule.hold(false)
    #expect(first)
    #expect(again)
  }

  @Test("a visit paused while the Mac is held lets go once, and not again as the window then leaves the front")
  func endingWhileHeld() {
    var rule = LetGoRule()
    _ = rule.hold(true)
    let ending = rule.ending()
    rule.wentOut()
    let after = rule.hold(false)
    #expect(ending)
    #expect(!after)
  }

  @Test("a visit only watched lets go of nothing as it ends")
  func watchedOwesNothing() {
    var rule = LetGoRule()
    let ending = rule.ending()
    #expect(!ending)
  }

  @Test("control taken, or anything sent, since the last let go is owed one as the visit ends")
  func owedAsItEnds() {
    var took = LetGoRule()
    took.took()
    let tookEnding = took.ending()
    var sent = LetGoRule()
    sent.sent()
    let sentSince = sent.sentSince
    sent.wentOut()
    let sentEnding = sent.ending()
    #expect(tookEnding)
    #expect(sentSince)
    #expect(!sentEnding)
  }
}
