import EchoLink
import Testing

@testable import EchoViewer

struct ReconnectRuleTests {
  private let rule = ReconnectRule()

  private func next(
    after error: LinkError,
    wasIn: Bool = true,
    stopped: Bool = false,
    reopening: Bool = false,
    since: Duration = .zero,
    tries: Int = 1,
    givenUp: Bool = false,
    otherAccount: Bool = false
  ) -> ReconnectRule.Step {
    let end = ReconnectRule.End(
      error: error,
      wasIn: wasIn,
      stopped: stopped,
      reopening: reopening,
      since: since,
      tries: tries,
      givenUp: givenUp,
      otherAccount: otherAccount
    )
    return rule.next(after: end)
  }

  @Test("a drop after the Mac let this one in is tried again every two seconds, for two minutes")
  func retries() {
    #expect(next(after: .closed) == .retry(after: .seconds(2)))
    #expect(next(after: .unreachable("a"), since: .seconds(117)) == .retry(after: .seconds(2)))
  }

  @Test("no try is made to start past the two minutes, so none lands after a Stop there let go")
  func noTryPastTwoMinutes() {
    #expect(next(after: .unreachable("a"), since: .seconds(118)) == .end(.cantReach(afterDrop: true)))
    #expect(next(after: .closed, since: .seconds(119), tries: 0) == .retry(after: .zero))
  }

  @Test("two minutes of tries after a drop end as a lost connection, not as never reached")
  func lostAfterTwoMinutes() {
    #expect(next(after: .unreachable("a"), since: .seconds(120)) == .end(.cantReach(afterDrop: true)))
    #expect(next(after: .unreachable("a"), wasIn: false) == .end(.cantReach(afterDrop: false)))
  }

  @Test("Tailscale off here ends a visit that never got in, and is tried again as a drop after the Mac let this one in")
  func tailscaleOff() {
    #expect(next(after: .tailscaleOff("a"), wasIn: false) == .end(.tailscaleOff))
    #expect(next(after: .tailscaleOff("a"), since: .seconds(117)) == .retry(after: .seconds(2)))
    #expect(next(after: .tailscaleOff("a"), since: .seconds(120)) == .end(.cantReach(afterDrop: true)))
  }

  @Test("a list this device couldn't save is tried again after a drop, and said once the tries ran out")
  func unsaved() {
    #expect(next(after: .pairedMacsUnsaved, wasIn: false) == .end(.unsaved))
    #expect(next(after: .pairedMacsUnsaved, since: .seconds(117)) == .retry(after: .seconds(2)))
    #expect(next(after: .pairedMacsUnsaved, since: .seconds(120)) == .end(.unsaved))
  }

  @Test("the first try after a drop goes at once, but after a link given up it waits, as standbys were tried already")
  func firstAtOnce() {
    #expect(next(after: .closed, tries: 0) == .retry(after: .zero))
    #expect(next(after: .closed, tries: 0, givenUp: true) == .retry(after: .seconds(2)))
  }

  @Test("Stop there ends the visit, never a reconnect")
  func stopped() {
    #expect(next(after: .closed, stopped: true) == .end(.stopped))
  }

  @Test("a Mac that never let this one in, said no, or answered with another key ends the visit at once")
  func neverIn() {
    #expect(next(after: .declined("a")) == .end(.notApproved))
    #expect(next(after: .otherKey("a")) == .end(.otherKey))
  }

  @Test("a try the Mac ends before its welcome, once it had let this one in, is tried again as a drop")
  func silentReconnect() {
    #expect(next(after: .refused("a")) == .retry(after: .seconds(2)))
    #expect(next(after: .refused("a"), since: .seconds(120)) == .end(.cantReach(afterDrop: true)))
  }

  @Test("a first try any Mac ends before its welcome is out of reach, as nobody there said no")
  func firstTryEndedBeforeWelcome() {
    #expect(next(after: .unreachable("a"), wasIn: false) == .end(.cantReach(afterDrop: false)))
    #expect(next(after: .refused("a"), wasIn: false) == .end(.cantReach(afterDrop: false)))
  }

  @Test("a scanned code that is good no more ends the visit, and is never tried again, as only a new code can help")
  func inviteSpent() {
    #expect(next(after: .inviteSpent("a", used: true)) == .end(.inviteSpent(used: true)))
    #expect(next(after: .inviteSpent("a", used: false), wasIn: false) == .end(.inviteSpent(used: false)))
    #expect(next(after: .otherMacPaired("a"), wasIn: false) == .end(.otherMacPaired))
  }

  @Test("an end while Echo reopens there is tried again every two seconds, never at once, for two minutes")
  func reopening() {
    #expect(next(after: .closed, stopped: true, reopening: true, tries: 0) == .retry(after: .seconds(2)))
    #expect(next(after: .unreachable("a"), reopening: true, since: .seconds(117)) == .retry(after: .seconds(2)))
    #expect(
      next(after: .unreachable("a"), reopening: true, since: .seconds(120)) == .end(.cantReach(afterDrop: true))
    )
    // The copy reopened there answers for itself: a no is a no.
    #expect(next(after: .declined("a"), reopening: true) == .end(.notApproved))
  }

  @Test("another account in front there ends the visit, even while Echo reopens there")
  func otherAccount() {
    for reopening in [false, true] {
      #expect(next(after: .closed, stopped: true, reopening: reopening, otherAccount: true) == .end(.otherAccount))
    }
  }

  @Test("an end is a reopen only when it follows Screen Recording off there")
  func reopens() {
    var watching = Watching(name: "a")
    watching.note(.ended)
    #expect(!ReconnectRule.reopens(watching))
    watching.note(.screenRecordingOff)
    #expect(ReconnectRule.reopens(watching))
    #expect(!ReconnectRule.reopens(nil))
  }
}
