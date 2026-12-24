import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct VisitStateHeardTests {
  @Test("a session connecting again leaves the paused picture be, and one comparing or asking shows it")
  func hearsWhereItGot() {
    var state = VisitState.open()
    _ = state.heard(.comparing(SampleCode.code))
    #expect(state.phase == .waiting(SampleCode.code, matched: false))
    _ = state.heard(.asking)
    #expect(state.phase == .waiting(nil, matched: true))
    _ = state.heard(.connecting)
    #expect(state.phase == .connecting)
    _ = state.heard(.connected(.sample()))
    state.retry(from: .sample())
    let heard = state.heard(.connecting)
    #expect(heard == nil)
    #expect(state.phase == .reconnecting(.sample()))
  }

  @Test("the first picture is counted to the moment it draws, and handed over once")
  func firstPictureOnce() {
    var state = VisitState.open()
    state.count((FirstPicture(), { .milliseconds(40) }))
    let before = state.heard(.connected(.sample(drawn: false)))
    #expect(before?.firstPicture == nil)
    #expect(state.first != nil)
    let drawn = state.heard(.connected(.sample()))
    #expect(drawn?.firstPicture?.line == "First picture in 40 ms over unknown: let in 40, drawn 0")
    #expect(state.first == nil)
    let after = state.heard(.connected(.sample()))
    #expect(after?.firstPicture == nil)
  }

  @Test("the Mac comes on stage once, as its first picture draws, and again only after the visit starts again")
  func comesOnStageOnce() {
    var state = VisitState.open()
    let choiceID = state.opened?.choiceID
    let undrawn = state.heard(.connected(.sample(drawn: false)))
    let drawn = state.heard(.connected(.sample()))
    let drawnAgain = state.heard(.connected(.sample()))
    state.retry(from: .sample())
    let afterDrop = state.heard(.connected(.sample()))
    state.end(.stopped)
    _ = state.tryAgain()
    let openedAgain = state.heard(.connected(.sample()))
    let cameOnStage = [undrawn, drawn, drawnAgain, afterDrop, openedAgain].map { $0?.cameOnStage }
    #expect(cameOnStage == [nil, choiceID, nil, nil, choiceID])
  }

  @Test("a visit opened with no key becomes the paired Mac's that let it in, and a code scanned is let go")
  func learnsWhichMac() {
    let key = KeyHash.sample("studio")
    var state = VisitState.open(to: .sample(key: nil, invite: .sample(for: key)))
    let comparing = state.heard(.comparing(SampleCode.code))
    #expect(state.opened?.invite != nil)
    let letIn = state.heard(.connected(.sample(named: "Studio", key: key)))
    #expect(state.opened?.key == key)
    #expect(state.opened?.name == "Studio")
    #expect(state.opened?.invite == nil)
    let another = state.heard(.connected(.sample(named: "Other", key: .sample("other"))))
    #expect(state.opened?.key == key)
    #expect([comparing, letIn, another].map { $0?.gotIn } == [false, true, false])
  }

  @Test("each session that gets in says so once, a reconnect's too, so the Mac counts as answering")
  func gotIn() {
    var state = VisitState.open(to: .sample())
    let first = state.heard(.connected(.sample()))
    let again = state.heard(.connected(.sample()))
    state.retry(from: .sample())
    let reconnecting = state.heard(.connecting)
    let back = state.heard(.connected(.sample()))
    #expect([first, again, reconnecting, back].map { $0?.gotIn ?? false } == [true, false, false, true])
  }

  @Test("the Mac a session got into stays the one reached after that session drops, until the visit is left")
  func gotIntoOutlastsTheSession() {
    var state = VisitState.open(to: .sample())
    #expect(state.gotInto == nil)
    _ = state.heard(.connected(.sample()))
    state.retry(from: .sample())
    #expect(state.gotInto == state.opened?.key)
    #expect(state.gotInto != nil)
    _ = state.leave()
    #expect(state.gotInto == nil)
  }

  @Test("a visit opened again after it ended has got into no Mac until a session of it does")
  func openedAgainGotIntoNone() {
    var state = VisitState.open(to: .sample())
    _ = state.heard(.connected(.sample()))
    state.end(.cantReach(afterDrop: true))
    _ = state.tryAgain()
    #expect(state.gotInto == nil)
    _ = state.heard(.connected(.sample()))
    #expect(state.gotInto != nil)
  }

  @Test("a code scanned is kept past an ending only for a Mac nobody answered for, while it can still be tried")
  func codeKept() {
    let invite = Invite.sample(for: .sample("studio"))
    var unanswered = VisitState.open(to: .sample(key: nil, invite: invite))
    unanswered.end(.cantReach(afterDrop: false))
    #expect(unanswered.opened?.invite == invite)
    var refused = VisitState.open(to: .sample(key: nil, invite: invite))
    refused.end(.notApproved)
    #expect(refused.opened?.invite == nil)
    var late = VisitState.open(to: .sample(key: nil, invite: invite, codeAge: Invites.lasting))
    late.end(.cantReach(afterDrop: false))
    #expect(late.opened?.invite == nil)
  }

  @Test("an ending stops the count to a first picture and leaves the person watching with nothing paused")
  func endingStops() {
    var state = VisitState.open()
    state.count((FirstPicture(), { .zero }))
    _ = state.connected(.sample())
    state.choose(.controlling)
    state.retry(from: .sample())
    state.end(.cantReach(afterDrop: true))
    #expect(state.first == nil)
    #expect(state.paused == nil)
    #expect(state.mode == .watching)
    #expect(state.connection == .idle)
  }

  @Test("the list of Macs follows the Mac being opened until its picture's display is known")
  func listFollows() {
    var state = VisitState()
    #expect(state.connection == .idle)
    #expect(state.visiting == nil)
    state.open(.sample(), showsStats: false)
    #expect(state.connection == .opening("work.local"))
    #expect(state.visiting == "work.local")
    _ = state.heard(.connected(.sample()))
    #expect(state.connection == .idle)
    #expect(state.visiting == "work.local")
  }

  @Test("what the visit's links carried counts on past each session that gave way")
  func carriedCountsOn() {
    var state = VisitState.open()
    let tally = LinkTally()
    tally.sent(1200)
    state.sessionGaveWay(tally)
    state.sessionGaveWay(nil)
    #expect(state.earlier.count == 1)
    #expect(state.carried(with: nil) == tally.carried)
    #expect(state.carried(with: tally.carried) == tally.carried + tally.carried)
  }

  @Test("the person at the Mac being asked about sound is said once, and a no only after an ask")
  func soundAskedOnce() {
    var state = VisitState.open()
    var watching = Watching.sample()
    watching.sound = .starting
    _ = state.heard(.connected(watching))
    watching.sound = .asking
    #expect(state.heard(.connected(watching))?.soundAsked == true)
    #expect(state.heard(.connected(watching))?.soundAsked != true)
    watching.sound = .denied
    #expect(state.heard(.connected(watching))?.soundRefused == true)
    watching.sound = .starting
    _ = state.heard(.connected(watching))
    watching.sound = .denied
    #expect(state.heard(.connected(watching))?.soundRefused != true)
  }
}
