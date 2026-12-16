import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct SoundAskTests {
  private static let setup = SoundSetup(epoch: 4, profile: .poorPath, cookie: Data([1]))

  private static func state(_ request: UInt32, _ answer: SoundAnswer) throws -> SoundEvent {
    .answered(try #require(SoundState(request: request, answer: answer)))
  }

  private static func wanted(_ request: UInt32, _ profile: SoundProfile?) throws -> SoundErrand {
    .say(.soundWanted(try #require(SoundWanted(request: request, profile: profile))))
  }

  // An ask welcomed again, its channel open, asked once for `profile`, pressed on the output `device`.
  private static func asked(_ profile: SoundProfile = .poorPath, on device: UInt32? = nil) -> SoundAsk {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressedOn(device.map { .on($0) } ?? OutputMark()), asking: profile)
    _ = ask.take(.opened(true))
    return ask
  }

  @Test("nothing is asked before a press, and a press opens the channel first, then asks once it is open")
  func askedOnlyOnPressOverAnOpenChannel() throws {
    var ask = SoundAsk()
    #expect(ask.take(.welcomed) == SoundSteps())
    #expect(ask.standing == .off)
    let pressed = ask.take(.pressedOn(OutputMark()), asking: .local)
    #expect(pressed.errand == .openChannel)
    #expect(ask.standing == .starting)
    #expect(ask.take(.opened(true)).errand == (try Self.wanted(1, .local)))
    #expect(ask.waitingOn == 1)
    _ = ask.take(.pressedOff)
    let again = ask.take(.pressedOn(OutputMark()), asking: .local)
    #expect(again.errand == (try Self.wanted(3, .local)))
  }

  @Test("a press before the second welcome waits for it, and opens the channel only then")
  func pressBeforeWelcome() throws {
    var ask = SoundAsk()
    #expect(ask.take(.pressedOn(OutputMark()), asking: .local) == SoundSteps())
    #expect(ask.standing == .starting)
    #expect(ask.take(.welcomed).errand == .openChannel)
    #expect(ask.take(.opened(true)).errand == (try Self.wanted(1, .local)))
  }

  @Test("a channel that can't open sends nothing at all, and the link's sound is lost")
  func noChannel() {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressedOn(OutputMark()))
    #expect(ask.take(.opened(false)).errand == nil)
    #expect(ask.standing == .lost)
    #expect(ask.take(.pressedOn(OutputMark())) == SoundSteps())
    #expect(ask.standing == .lost)
  }

  @Test("a mute while the channel opens leaves nothing to say, and the channel opening asks nothing")
  func muteWhileOpening() {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressedOn(OutputMark()))
    let muted = ask.take(.pressedOff)
    #expect(muted.silence)
    #expect(muted.errand == nil)
    #expect(ask.take(.opened(true)) == SoundSteps())
    #expect(ask.standing == .off)
  }

  @Test("a Mac that spoke without welcoming again is never asked, and a press there is unavailable at once")
  func olderMacNeverAsked() {
    var ask = SoundAsk()
    _ = ask.take(.spoke)
    #expect(ask.take(.pressedOn(OutputMark())) == SoundSteps())
    #expect(ask.standing == .unavailable)
  }

  @Test("sound plays only after the configured answer and the ready, and is on once the Mac listens")
  func setupInTwoSteps() throws {
    var ask = Self.asked()
    let setup = try #require(Self.setup)
    #expect(ask.take(try Self.state(1, .listening)) == SoundSteps())
    #expect(ask.take(try Self.state(1, .configured(setup))).prepare == setup)
    let ready = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    #expect(ready.errand == .ready(.soundReady(try #require(SoundReady(request: 1, epoch: 4))), epoch: 4))
    #expect(ask.standing == .starting)
    _ = ask.take(try Self.state(1, .listening))
    #expect(ask.standing == .on)
    #expect(ask.epoch == 4)
  }

  @Test("a configured answer is taken once: a second, even with a newer epoch, readies nothing")
  func configuredOnce() throws {
    var ask = Self.asked()
    let first = try #require(Self.setup)
    let second = try #require(SoundSetup(epoch: 5, profile: .poorPath, cookie: Data([1])))
    _ = ask.take(try Self.state(1, .configured(first)))
    #expect(ask.take(try Self.state(1, .configured(second))) == SoundSteps())
    #expect(ask.take(.prepared(request: 1, epoch: 5, ready: true)) == SoundSteps())
    let ready = ControlMessage.soundReady(try #require(SoundReady(request: 1, epoch: 4)))
    #expect(ask.take(.prepared(request: 1, epoch: 4, ready: true)).errand == .ready(ready, epoch: 4))
  }

  @Test("a setup made ready after a mute, or for an older request, readies and plays nothing")
  func staleSetups() throws {
    var ask = Self.asked()
    let setup = try #require(Self.setup)
    _ = ask.take(try Self.state(1, .configured(setup)))
    _ = ask.take(.pressedOff)
    #expect(ask.take(.prepared(request: 1, epoch: 4, ready: true)) == SoundSteps())
    _ = ask.take(.pressedOn(OutputMark()))
    #expect(ask.take(try Self.state(1, .configured(setup))) == SoundSteps())
    #expect(ask.take(.prepared(request: 1, epoch: 4, ready: true)) == SoundSteps())
  }

  @Test("stopping tells a Mac that was asked, silences at once, and a later answer starts nothing")
  func stopping() throws {
    var ask = Self.asked()
    let steps = ask.take(.pressedOff)
    #expect(steps.silence)
    #expect(steps.errand == (try Self.wanted(2, nil)))
    #expect(ask.take(try Self.state(1, .configured(try #require(Self.setup)))) == SoundSteps())
    #expect(ask.standing == .off)
  }

  @Test("a press to hear while sound is asked changes nothing, and one to mute only ever stops")
  func pressesCarryIntent() throws {
    var ask = Self.asked()
    #expect(ask.take(.pressedOn(OutputMark())) == SoundSteps())
    _ = ask.take(.pressedOff)
    let again = ask.take(.pressedOff)
    #expect(again.errand == nil)
    #expect(ask.standing == .off)
  }

  @Test("a Mac that says nothing in time leaves sound unavailable, and is told none")
  func noAnswer() throws {
    var ask = Self.asked()
    let steps = ask.take(.noAnswer(1))
    #expect(ask.standing == .unavailable)
    #expect(steps.errand == (try Self.wanted(2, nil)))
  }

  @Test("the Mac stopping or refusing silences, and a decoder that couldn't be made leaves sound unavailable")
  func endings() throws {
    var stopped = Self.asked()
    #expect(stopped.take(try Self.state(1, .stopped)).silence)
    #expect(stopped.standing == .off)
    #expect(stopped.take(.pressedOff).errand == nil)
    var denied = Self.asked()
    _ = denied.take(try Self.state(1, .denied))
    #expect(denied.standing == .denied)
    var failed = Self.asked()
    _ = failed.take(try Self.state(1, .configured(try #require(Self.setup))))
    _ = failed.take(.prepared(request: 1, epoch: 4, ready: false))
    #expect(failed.standing == .unavailable)
  }

  @Test(
    "the Mac ending a press is answered with an ask for no sound, so a press after is read as fresh, not carried on"
  )
  func endedThenPressedAgain() throws {
    for answer in [SoundAnswer.unavailable, .denied, .stopped, .off] {
      var ask = Self.asked()
      let ended = ask.take(try Self.state(1, answer))
      #expect(ended.silence)
      #expect(ended.errand == (try Self.wanted(2, nil)))
      #expect(ask.take(try Self.state(2, .off)) == SoundSteps())
      #expect(ask.take(.pressedOn(OutputMark())).errand == (try Self.wanted(3, .poorPath)))
    }
  }

  @Test("an output that changed stops only its own setup, never a later one")
  func outputEndedScoped() throws {
    var ask = Self.asked()
    _ = ask.take(try Self.state(1, .configured(try #require(Self.setup))))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    #expect(ask.take(.outputEnded(epoch: 3)) == SoundSteps())
    #expect(ask.standing == .starting)
    #expect(ask.take(.outputEnded(epoch: 4)).silence)
    #expect(ask.standing == .off)
  }

  @Test("a configured answer with an epoch used before, or a profile costlier than asked, leaves sound unavailable")
  func strictSetup() throws {
    let costly = try #require(SoundSetup(epoch: 4, profile: .local, cookie: Data([1])))
    var dearer = Self.asked(.cellular)
    let refused = dearer.take(try Self.state(1, .configured(costly)))
    #expect(refused.prepare == nil)
    #expect(dearer.standing == .unavailable)
    var reused = Self.asked(.local)
    #expect(reused.take(try Self.state(1, .configured(costly))).prepare == costly)
    _ = reused.take(.pressedOff)
    _ = reused.take(.pressedOn(OutputMark()), asking: .local)
    #expect(reused.take(try Self.state(3, .configured(costly))).prepare == nil)
    #expect(reused.standing == .unavailable)
  }

  @Test("each of the Mac's words has a wait of its own, so the first running out after it spoke ends nothing")
  func waitsByNumber() throws {
    var ask = Self.asked(.local)
    let first = try #require(ask.waitingOn)
    _ = ask.take(try Self.state(1, .configured(try #require(Self.setup))))
    #expect(ask.waitingOn == nil)
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    let second = try #require(ask.waitingOn)
    #expect(second != first)
    // Once ready, the wait covers the capture's start as well.
    #expect(ask.waitLasts == SoundWaits.captureStart + SoundWaits.answer)
    #expect(ask.take(.noAnswer(first)) == SoundSteps())
    #expect(ask.standing == .starting)
    _ = ask.take(.noAnswer(second))
    #expect(ask.standing == .unavailable)
  }

  @Test("once the link's datagrams end, what was asked stops and a press says the sound is lost")
  func unheard() throws {
    var ask = Self.asked()
    let steps = ask.take(.unheard)
    #expect(steps.silence)
    #expect(ask.standing == .lost)
    #expect(ask.take(.pressedOn(OutputMark())) == SoundSteps())
    #expect(ask.standing == .lost)
  }

  @Test("while the person at the Mac is asked, nothing runs out, a yes sets sound up and a no says not allowed")
  func personAsked() throws {
    var allowed = Self.asked()
    #expect(allowed.waitingOn == 1)
    #expect(allowed.take(try Self.state(1, .asking)) == SoundSteps())
    #expect(allowed.standing == .asking)
    #expect(allowed.waitingOn == nil)
    #expect(allowed.take(.noAnswer(1)) == SoundSteps())
    #expect(allowed.take(.pressedOn(OutputMark())) == SoundSteps())
    let setup = try #require(Self.setup)
    #expect(allowed.take(try Self.state(1, .configured(setup))).prepare == setup)
    #expect(allowed.standing == .starting)
    var refused = Self.asked()
    _ = refused.take(try Self.state(1, .asking))
    #expect(refused.take(try Self.state(1, .denied)).silence)
    #expect(refused.standing == .denied)
    var muted = Self.asked()
    _ = muted.take(try Self.state(1, .asking))
    #expect(muted.take(.pressedOff).errand == (try Self.wanted(2, nil)))
    #expect(muted.standing == .off)
  }

  @Test("a network that changes the profile asks again in it while the same ask stands, and changes nothing else")
  func rerouted() throws {
    var playing = Self.asked(.tailnet)
    let setup = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    _ = playing.take(try Self.state(1, .configured(setup)))
    _ = playing.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = playing.take(try Self.state(1, .listening))
    #expect(playing.profile == .tailnet)
    #expect(playing.take(.rerouted, asking: .tailnet) == SoundSteps())
    let steps = playing.take(.rerouted, asking: .cellular)
    #expect(steps.errand == (try Self.wanted(2, .cellular)))
    #expect(steps.silence)
    #expect(playing.standing == .starting)
    #expect(playing.profile == nil)
    var asking = Self.asked(.tailnet)
    _ = asking.take(try Self.state(1, .asking))
    #expect(asking.take(.rerouted, asking: .lowData).errand == (try Self.wanted(2, .lowData)))
    var off = SoundAsk()
    _ = off.take(.welcomed)
    #expect(off.take(.rerouted, asking: .cellular) == SoundSteps())
    var held = SoundAsk()
    _ = held.take(.pressedOn(OutputMark()), asking: .tailnet)
    #expect(held.take(.rerouted, asking: .cellular) == SoundSteps())
    _ = held.take(.welcomed)
    #expect(held.take(.opened(true)).errand == (try Self.wanted(1, .cellular)))
  }

  @Test(
    "the link's sound ending while the person at the Mac is asked says it was lost, and the answer after is not taken"
  )
  func lostWhileAsking() throws {
    var ask = Self.asked()
    _ = ask.take(try Self.state(1, .asking))
    #expect(ask.take(.unheard).silence)
    #expect(ask.standing == .lost)
    #expect(ask.take(try Self.state(1, .configured(try #require(Self.setup)))) == SoundSteps())
  }

  @Test("the Mac stopping an ask a change of network replaced stops the press, so the newer ask isn't heard instead")
  func stoppedThroughReroute() throws {
    var ask = Self.asked(.tailnet)
    let setup = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    _ = ask.take(try Self.state(1, .configured(setup)))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = ask.take(try Self.state(1, .listening))
    _ = ask.take(.rerouted, asking: .cellular)
    let steps = ask.take(try Self.state(1, .stopped))
    #expect(steps.silence)
    #expect(steps.errand == (try Self.wanted(3, nil)))
    #expect(ask.standing == .off)
    #expect(ask.take(try Self.state(2, .configured(try #require(Self.setup)))) == SoundSteps())
    var pressedAgain = Self.asked(.tailnet)
    _ = pressedAgain.take(try Self.state(1, .listening))
    _ = pressedAgain.take(.rerouted, asking: .cellular)
    _ = pressedAgain.take(.pressedOff)
    _ = pressedAgain.take(.pressedOn(OutputMark()), asking: .cellular)
    #expect(pressedAgain.take(try Self.state(1, .stopped)) == SoundSteps())
  }

  @Test("each step has the link do at most one thing, and a mute while a setup is made leaves its ready unsaid")
  func everyErrandInOrder() throws {
    let tailnet = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    let cellular = try #require(SoundSetup(epoch: 5, profile: .cellular, cookie: Data([2])))
    let ready = ControlMessage.soundReady(try #require(SoundReady(request: 1, epoch: 4)))
    var ask = SoundAsk()
    let life: [(SoundEvent, SoundProfile, SoundSteps)] = [
      (.welcomed, .tailnet, SoundSteps()),
      (.pressedOn(OutputMark()), .tailnet, SoundSteps(errand: .openChannel)),
      (.opened(true), .tailnet, SoundSteps(errand: try Self.wanted(1, .tailnet))),
      (try Self.state(1, .asking), .tailnet, SoundSteps()),
      (try Self.state(1, .configured(tailnet)), .tailnet, SoundSteps(prepare: tailnet)),
      (.prepared(request: 1, epoch: 4, ready: true), .tailnet, SoundSteps(errand: .ready(ready, epoch: 4))),
      (try Self.state(1, .listening), .tailnet, SoundSteps()),
      (.rerouted, .cellular, SoundSteps(errand: try Self.wanted(2, .cellular), silence: true)),
      (try Self.state(2, .configured(cellular)), .cellular, SoundSteps(prepare: cellular)),
      (.pressedOff, .cellular, SoundSteps(errand: try Self.wanted(3, nil), silence: true)),
      (.prepared(request: 2, epoch: 5, ready: true), .cellular, SoundSteps()),
      (try Self.state(2, .listening), .cellular, SoundSteps()),
    ]
    for (index, (event, profile, done)) in life.enumerated() {
      #expect(ask.take(event, asking: profile) == done, "step \(index)")
    }
  }

  @Test("headphones out as a change of network replaced their setup still stop the press, but not one pressed after")
  func outputEndedThroughReroute() throws {
    let setup = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    var ask = Self.asked(.tailnet)
    _ = ask.take(try Self.state(1, .configured(setup)))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = ask.take(try Self.state(1, .listening))
    _ = ask.take(.rerouted, asking: .cellular)
    let steps = ask.take(.outputEnded(epoch: 4))
    #expect(steps.silence)
    #expect(steps.errand == (try Self.wanted(3, nil)))
    #expect(ask.standing == .off)
    var pressedAgain = Self.asked(.tailnet)
    _ = pressedAgain.take(try Self.state(1, .configured(setup)))
    _ = pressedAgain.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = pressedAgain.take(.rerouted, asking: .cellular)
    _ = pressedAgain.take(.pressedOff)
    _ = pressedAgain.take(.pressedOn(OutputMark()), asking: .cellular)
    #expect(pressedAgain.take(.outputEnded(epoch: 4)) == SoundSteps())
    #expect(pressedAgain.standing == .starting)
  }

  // Headphones, the output 1, taken out.
  private static func headphonesOut(_ mark: OutputMark) -> Bool {
    mark.gone(losses: 0) { $0.id != 1 }
  }

  @Test("headphones out between a change of network's two speakers stop the press as its new speaker is made ready")
  func outputLostBetweenSpeakers() throws {
    let tailnet = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    let cellular = try #require(SoundSetup(epoch: 5, profile: .cellular, cookie: Data([2])))
    var ask = Self.asked(.tailnet, on: 1)
    _ = ask.take(try Self.state(1, .configured(tailnet)))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = ask.take(try Self.state(1, .listening))
    _ = ask.take(.rerouted, asking: .cellular)
    _ = ask.take(try Self.state(2, .configured(cellular)), asking: .cellular, lost: Self.headphonesOut)
    let steps = ask.take(.prepared(request: 2, epoch: 5, ready: true), asking: .cellular, lost: Self.headphonesOut)
    #expect(steps.silence)
    #expect(steps.errand == (try Self.wanted(3, nil)))
    #expect(ask.standing == .off)
    // Pressed again on the speaker beside the person, the headphones gone before the press are no part of it.
    var pressedAfter = Self.asked(.tailnet, on: 2)
    #expect(pressedAfter.outputMark == .on(2))
    _ = pressedAfter.take(try Self.state(1, .configured(tailnet)))
    let first = pressedAfter.take(.prepared(request: 1, epoch: 4, ready: true), lost: Self.headphonesOut)
    #expect(first.errand == .ready(.soundReady(try #require(SoundReady(request: 1, epoch: 4))), epoch: 4))
  }

  @Test("the output of a setup a change of network replaced ending after the link's sound was lost leaves it lost")
  func outputEndedAfterLost() throws {
    let setup = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    var ask = Self.asked(.tailnet)
    _ = ask.take(try Self.state(1, .configured(setup)))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = ask.take(try Self.state(1, .listening))
    _ = ask.take(.rerouted, asking: .cellular)
    _ = ask.take(.unheard)
    #expect(ask.standing == .lost)
    #expect(ask.take(.outputEnded(epoch: 4)) == SoundSteps())
    #expect(ask.standing == .lost)
  }

  @Test("headphones out before the press's first speaker was ready, its setup replaced meanwhile, stop the press")
  func outputLostBeforeFirstReady() throws {
    let tailnet = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    let cellular = try #require(SoundSetup(epoch: 5, profile: .cellular, cookie: Data([2])))
    var ask = Self.asked(.tailnet, on: 1)
    _ = ask.take(try Self.state(1, .configured(tailnet)))
    // A change of network comes ahead of the first speaker's ready, which is then let go unheard.
    _ = ask.take(.rerouted, asking: .cellular)
    #expect(ask.take(.prepared(request: 1, epoch: 4, ready: true), asking: .cellular) == SoundSteps())
    _ = ask.take(try Self.state(2, .configured(cellular)), asking: .cellular, lost: Self.headphonesOut)
    let steps = ask.take(.prepared(request: 2, epoch: 5, ready: true), asking: .cellular, lost: Self.headphonesOut)
    #expect(steps.silence)
    #expect(steps.errand == (try Self.wanted(3, nil)))
    #expect(ask.standing == .off)
    // The same while the person on the Mac is asked: lost while waiting, the first speaker never plays.
    var waited = Self.asked(.tailnet, on: 1)
    _ = waited.take(try Self.state(1, .asking))
    _ = waited.take(try Self.state(1, .configured(tailnet)), lost: Self.headphonesOut)
    let first = waited.take(.prepared(request: 1, epoch: 4, ready: true), lost: Self.headphonesOut)
    #expect(first.errand == (try Self.wanted(2, nil)))
    #expect(waited.standing == .off)
  }

  @Test("a stopped answer for an ask a change of network replaced, after the link's sound was lost, leaves it lost")
  func stoppedAfterLost() throws {
    let setup = try #require(SoundSetup(epoch: 4, profile: .tailnet, cookie: Data([1])))
    var ask = Self.asked(.tailnet)
    _ = ask.take(try Self.state(1, .configured(setup)))
    _ = ask.take(.prepared(request: 1, epoch: 4, ready: true))
    _ = ask.take(.rerouted, asking: .cellular)
    _ = ask.take(.unheard)
    #expect(ask.take(try Self.state(1, .stopped)) == SoundSteps())
    #expect(ask.standing == .lost)
  }
}
