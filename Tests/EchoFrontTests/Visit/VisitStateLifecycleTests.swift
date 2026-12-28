import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct VisitStateLifecycleTests {
  @Test("each Mac opened starts from nothing of the last, under a serial of its own")
  func opensFresh() throws {
    var state = VisitState.open()
    let first = try #require(state.serial)
    _ = state.connected(.sample())
    state.choose(.controlling)
    state.show(scale: .actual)
    state.pulsed()
    _ = state.leave()
    #expect(state.opened == nil)
    #expect(!state.runs)
    state.open(.sample("home.local"), showsStats: true)
    #expect(state.serial != first)
    #expect(state.runs)
    #expect(state.phase == .connecting)
    #expect(state.mode == .watching)
    #expect(!state.tookControl)
    #expect(state.scale == .fit)
    #expect(state.pulse == 0)
    #expect(state.showsStats)
  }

  @Test("leaving stops the attempt at once unless the Mac has this device in now, so a reconnect's dial goes with it")
  func leavingStopsAttempt() {
    var asking = VisitState.open()
    var letIn = VisitState.open()
    _ = letIn.connected(.sample())
    var reconnecting = VisitState.open()
    _ = reconnecting.connected(.sample())
    reconnecting.retry(from: .sample())
    var ended = VisitState.open()
    ended.end(.stopped)
    var none = VisitState()
    let left = [asking.leave(), letIn.leave(), reconnecting.leave(), ended.leave(), none.leave()]
    #expect(left.map { $0?.stopsAttempt } == [true, false, true, false, nil])
  }

  @Test("the last copy of a visit left is written only if control was taken in it, and until it has drained")
  func lastCopy() throws {
    var state = VisitState.open()
    let watched = try #require(state.serial)
    _ = state.connected(.sample())
    #expect(!state.writesCopy(from: watched))
    let leftWatched = state.leave()
    #expect(leftWatched?.left == nil)
    #expect(!state.writesCopy(from: watched))

    state.open(.sample(), showsStats: false)
    let controlled = try #require(state.serial)
    _ = state.connected(.sample())
    state.choose(.controlling)
    state.choose(.watching)
    #expect(state.writesCopy(from: controlled))
    let leftControlled = state.leave()
    #expect(leftControlled?.left == controlled)
    state.open(.sample("home.local"), showsStats: false)
    let next = try #require(state.serial)
    #expect(state.writesCopy(from: controlled))
    #expect(!state.writesCopy(from: next))
    state.drained(left: controlled)
    #expect(!state.writesCopy(from: controlled))
  }

  @Test("a visit left earlier that drains late never ends the wait for the last copy of one left since")
  func earlierDrainKeepsLater() throws {
    var state = VisitState.open()
    let first = try #require(state.serial)
    state.choose(.controlling)
    _ = state.leave()
    state.open(.sample("home.local"), showsStats: false)
    let second = try #require(state.serial)
    state.choose(.controlling)
    _ = state.leave()
    state.drained(left: first)
    #expect(state.writesCopy(from: second))
    #expect(!state.writesCopy(from: first))
    state.drained(left: nil)
    #expect(state.writesCopy(from: second))
  }

  @Test("a paused visit is the same opening under a new serial with its sessions stopped, and only then is it resumed")
  func pausedGoesOn() throws {
    var state = VisitState.open()
    let before = try #require(state.serial)
    let early = state.resume()
    _ = state.connected(.sample())
    state.choose(.controlling)
    let paused = state.pause()
    #expect(paused == VisitState.Leaving(stopsAttempt: false, left: before))
    #expect(state.serial != before)
    #expect(state.opened?.opening == before)
    #expect(!state.isCurrent(before))
    #expect(state.writesCopy(from: before))
    #expect(!state.runs)
    let pausedTwice = state.pause()
    let resumed = state.resume()
    #expect(state.runs)
    let resumedTwice = state.resume()
    #expect(pausedTwice == nil)
    #expect([early, resumed, resumedTwice] == [false, true, false])
  }

  @Test("control given back while a visit is paused comes back watched, and counts as no switch of the person's")
  func givenBackWhilePaused() {
    var state = VisitState.open()
    _ = state.connected(.sample())
    state.choose(.controlling)
    _ = state.pause()
    let switches = state.switches
    let had = state.giveBackPaused()
    #expect(had)
    #expect(state.chosen == .watching)
    #expect(state.switches == switches)
    let again = state.giveBackPaused()
    #expect(!again)
  }

  @Test("nothing pauses where no session runs: with no Mac open, or once the visit ended")
  func nothingToPause() {
    var none = VisitState()
    var ended = VisitState.open()
    ended.end(.stopped)
    let paused = [none.pause(), ended.pause()]
    let resumed = ended.resume()
    #expect(paused == [nil, nil])
    #expect(!resumed)
  }

  @Test("a paused visit that was let in shows its picture paused and comes back with the control the person had")
  func pausedComesBack() {
    var state = VisitState.open()
    _ = state.connected(.sample())
    state.choose(.controlling)
    _ = state.pause()
    #expect(state.isLetIn)
    #expect(state.mode == .watching)
    #expect(state.chosen == .controlling)
    guard case .reconnecting = state.phase else {
      Issue.record("the paused visit isn't reconnecting")
      return
    }
    _ = state.connected(.sample())
    #expect(state.mode == .controlling)
  }

  @Test("a visit paused before the Mac let this device in stops its attempt and shows Connecting at once as it goes on")
  func pausedBeforeLetIn() {
    var state = VisitState.open()
    let paused = state.pause()
    #expect(paused?.stopsAttempt == true)
    #expect(!state.isLetIn)
    #expect(state.connectingShown)
    #expect(state.phase == .connecting)
  }

  @Test("pausing forgets the passing note, the first picture counted and the wait counted")
  func pausingForgets() {
    var state = VisitState.open()
    state.show(note: "The clipboard there can’t be read.")
    state.count((FirstPicture(), { .zero }))
    _ = state.waitMovedOn()
    #expect(state.waited == .connecting)
    _ = state.pause()
    #expect(state.passingNote == nil)
    #expect(state.first == nil)
    #expect(state.waited == nil)
  }

  @Test("an ended visit opened again keeps its serial and runs, and one that hasn't ended doesn't start again")
  func triedAgain() throws {
    var state = VisitState.open()
    let serial = try #require(state.serial)
    let early = state.tryAgain()
    state.choose(.controlling)
    state.end(.cantReach(afterDrop: true))
    #expect(state.visiting == nil)
    let again = state.tryAgain()
    #expect([early, again] == [false, true])
    #expect(state.serial == serial)
    #expect(state.runs)
    #expect(state.phase == .connecting)
    #expect(state.visiting == "work.local")
    #expect(!state.writesCopy(from: serial))
  }

  @Test("trying again forgets the passing note from before the visit ended")
  func tryingAgainForgetsNote() {
    var state = VisitState.open()
    state.show(note: "The clipboard there can’t be read.")
    state.end(.cantReach(afterDrop: true))
    _ = state.tryAgain()
    #expect(state.passingNote == nil)
  }

  @Test("saying the codes differ cuts the visit off from its connection, only while a code is compared")
  func codesDiffer() throws {
    var state = VisitState.open()
    let serial = try #require(state.serial)
    let early = state.codesDiffer()
    _ = state.heard(.comparing(SampleCode.code))
    let differ = state.codesDiffer()
    #expect([early, differ] == [false, true])
    #expect(!state.isCurrent(serial))
    #expect(!state.runs)
  }

  @Test("saying the codes match shows them matched, and after that they can't be said to differ")
  func codesMatched() {
    var connecting = VisitState.open()
    let early = connecting.codesMatched()
    var state = VisitState.open()
    _ = state.heard(.comparing(SampleCode.code))
    let matched = state.codesMatched()
    #expect(state.phase == .waiting(SampleCode.code, matched: true))
    let differ = state.codesDiffer()
    #expect([early, matched, differ] == [false, true, false])
  }

  @Test("pairing again is only for the visit that asked: it goes on with no key to expect, counting from nothing")
  func pairedAgain() throws {
    var state = VisitState.open()
    let serial = try #require(state.serial)
    #expect(state.pairsAgain == nil)
    state.sessionGaveWay(LinkTally())
    state.end(.otherKey)
    #expect(state.pairsAgain?.serial == serial)
    let stale = state.pairAgain(from: serial + 1)
    #expect(state.isEnded)
    let paired = state.pairAgain(from: serial)
    #expect(!state.isCurrent(serial))
    #expect(state.opened?.key == nil)
    #expect(state.earlier.isEmpty)
    #expect(state.runs)
    #expect(state.phase == .connecting)
    let twice = state.pairAgain(from: serial)
    #expect([stale, paired, twice] == [false, true, false])
  }

  @Test("why pairing again failed is said only to the visit that asked")
  func pairAgainFailed() throws {
    var state = VisitState.open()
    let serial = try #require(state.serial)
    state.end(.otherKey)
    let stale = state.pairAgainFailed("It couldn’t be saved.", from: serial + 1)
    #expect(state.pairAgainFailed == nil)
    let said = state.pairAgainFailed("It couldn’t be saved.", from: serial)
    #expect(state.pairAgainFailed == "It couldn’t be saved.")
    #expect([stale, said] == [false, true])
  }

  @Test("only the newest input made sends, whichever visit made the ones before")
  func newestInputSends() {
    var state = VisitState.open()
    let first = state.beginInput()
    #expect(state.sends(input: first))
    _ = state.leave()
    #expect(state.sends(input: first))
    state.open(.sample("home.local"), showsStats: false)
    let second = state.beginInput()
    #expect(!state.sends(input: first))
    #expect(state.sends(input: second))
  }

  @Test("a Mac asked for is the one under way at its address or by its key, until its visit ends")
  func sameMac() {
    var state = VisitState.open()
    #expect(state.isVisiting("work.local", key: nil))
    #expect(state.isVisiting("100.64.0.7", key: .sample("work")))
    #expect(!state.isVisiting("home.local", key: .sample("home")))
    state.end(.stopped)
    #expect(!state.isVisiting("work.local", key: .sample("work")))
    let none = VisitState()
    #expect(!none.isVisiting("work.local", key: nil))
  }

  @Test("another paired Mac answering at the visited Mac's address is not the one under way")
  func otherKeySameAddress() {
    let state = VisitState.open()
    #expect(!state.isVisiting("work.local", key: .sample("home")))
    let unpaired = VisitState.open(to: .sample(key: nil))
    #expect(unpaired.isVisiting("work.local", key: .sample("home")))
  }

  @Test("a wait is counted afresh only when it begins, changes or ends, and a paused visit's from its return")
  func waitsCounted() {
    var state = VisitState.open()
    let began = state.waitMovedOn()
    #expect(state.waited == .connecting)
    state.waitLasted()
    let same = state.waitMovedOn()
    #expect(state.stillWaiting)
    _ = state.connected(.sample())
    let ended = state.waitMovedOn()
    #expect(state.waited == nil)
    #expect(!state.stillWaiting)
    state.retry(from: .sample())
    let changed = state.waitMovedOn()
    #expect(state.waited == .reconnecting)
    state.reconnectingLasted()
    _ = state.pause()
    let paused = state.waitMovedOn()
    #expect(state.waited == nil)
    _ = state.resume()
    let returned = state.waitMovedOn()
    #expect(!state.reconnectingShown)
    #expect([began, same, ended, changed, paused, returned] == [true, false, true, true, false, true])
  }
}
