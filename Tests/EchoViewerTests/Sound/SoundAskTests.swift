import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct SoundAskTests {
  private static let setup = SoundSetup(epoch: 4, profile: .poorPath, cookie: Data([1]))

  private static func state(_ request: UInt32, _ answer: SoundAnswer) throws -> SoundEvent {
    .answered(try #require(SoundState(request: request, answer: answer)))
  }

  @Test("nothing is asked before a press, and a press before the second welcome is asked once it comes")
  func askedOnlyOnPressAfterWelcome() throws {
    var ask = SoundAsk()
    #expect(ask.take(.welcomed).send.isEmpty)
    #expect(ask.standing == .off)
    var early = SoundAsk()
    #expect(early.take(.pressed(true), asking: .local).send.isEmpty)
    #expect(early.standing == .starting)
    let steps = early.take(.welcomed)
    #expect(steps.send == [.soundWanted(try #require(SoundWanted(request: 1, profile: .local)))])
    #expect(early.waitingOn == 1)
  }

  @Test("a Mac that spoke without welcoming again is never asked, and a press there is unavailable at once")
  func olderMacNeverAsked() {
    var ask = SoundAsk()
    _ = ask.take(.spoke)
    #expect(ask.take(.pressed(true)).send.isEmpty)
    #expect(ask.standing == .unavailable)
  }

  @Test("sound plays only after the configured answer, the ready and the listening answer, in that order")
  func setupInTwoSteps() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true))
    let setup = try #require(Self.setup)
    #expect(ask.take(try Self.state(1, .listening)) == SoundSteps())
    #expect(ask.take(try Self.state(1, .configured(setup))).prepare == setup)
    let ready = ask.take(.prepared(request: 1, epoch: 4))
    #expect(ready.send == [.soundReady(try #require(SoundReady(request: 1, epoch: 4)))])
    #expect(ask.standing == .starting)
    _ = ask.take(try Self.state(1, .listening))
    #expect(ask.standing == .on)
    #expect(ask.epoch == 4)
  }

  @Test("an answer to an older request is ignored, as is a decoder made for one")
  func onlyTheNewest() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true))
    _ = ask.take(.pressed(false))
    _ = ask.take(.pressed(true))
    let setup = try #require(Self.setup)
    #expect(ask.take(try Self.state(1, .configured(setup))) == SoundSteps())
    #expect(ask.take(.prepared(request: 1, epoch: 4)) == SoundSteps())
    #expect(ask.take(try Self.state(3, .configured(setup))).prepare == setup)
  }

  @Test("stopping tells a Mac that was asked, silences at once, and a later answer starts nothing")
  func stopping() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true))
    let steps = ask.take(.pressed(false))
    #expect(steps.silence)
    #expect(steps.send == [.soundWanted(try #require(SoundWanted(request: 2, profile: nil)))])
    let setup = try #require(Self.setup)
    #expect(ask.take(try Self.state(1, .configured(setup))) == SoundSteps())
    #expect(ask.standing == .off)
  }

  @Test("a Mac that says nothing in time leaves sound unavailable, and is told none")
  func noAnswer() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true))
    let steps = ask.take(.noAnswer(1))
    #expect(ask.standing == .unavailable)
    #expect(steps.send == [.soundWanted(try #require(SoundWanted(request: 2, profile: nil)))])
  }

  @Test("the Mac stopping or refusing silences, and a decoder that couldn't be made leaves sound unavailable")
  func endings() throws {
    var stopped = SoundAsk()
    _ = stopped.take(.welcomed)
    _ = stopped.take(.pressed(true))
    #expect(stopped.take(try Self.state(1, .stopped)).silence)
    #expect(stopped.standing == .off)
    var denied = SoundAsk()
    _ = denied.take(.welcomed)
    _ = denied.take(.pressed(true))
    _ = denied.take(try Self.state(1, .denied))
    #expect(denied.standing == .denied)
    var failed = SoundAsk()
    _ = failed.take(.welcomed)
    _ = failed.take(.pressed(true))
    _ = failed.take(try Self.state(1, .configured(try #require(Self.setup))))
    _ = failed.take(.prepared(request: 1, epoch: nil))
    #expect(failed.standing == .unavailable)
  }

  @Test("a press goes by where the link's ask stands: it asks when nothing is asked, and stops what is")
  func toggled() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    let asked = ask.take(.toggled, asking: .local)
    #expect(asked.send == [.soundWanted(try #require(SoundWanted(request: 1, profile: .local)))])
    let stopped = ask.take(.toggled)
    #expect(stopped.send == [.soundWanted(try #require(SoundWanted(request: 2, profile: nil)))])
    #expect(ask.standing == .off)
  }

  @Test("a configured answer with an epoch used before, or a profile costlier than asked, leaves sound unavailable")
  func strictSetup() throws {
    let costly = try #require(SoundSetup(epoch: 4, profile: .local, cookie: Data([1])))
    var dearer = SoundAsk()
    _ = dearer.take(.welcomed)
    _ = dearer.take(.pressed(true), asking: .cellular)
    let refused = dearer.take(try Self.state(1, .configured(costly)))
    #expect(refused.prepare == nil)
    #expect(dearer.standing == .unavailable)
    var reused = SoundAsk()
    _ = reused.take(.welcomed)
    _ = reused.take(.pressed(true), asking: .local)
    #expect(reused.take(try Self.state(1, .configured(costly))).prepare == costly)
    _ = reused.take(.pressed(false))
    _ = reused.take(.pressed(true), asking: .local)
    #expect(reused.take(try Self.state(3, .configured(costly))).prepare == nil)
    #expect(reused.standing == .unavailable)
  }

  @Test("each of the Mac's words has a wait of its own, so the first running out after it spoke ends nothing")
  func waitsByNumber() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true), asking: .local)
    let first = try #require(ask.waitingOn)
    _ = ask.take(try Self.state(1, .configured(try #require(Self.setup))))
    #expect(ask.waitingOn == nil)
    _ = ask.take(.prepared(request: 1, epoch: 4))
    let second = try #require(ask.waitingOn)
    #expect(second != first)
    #expect(ask.take(.noAnswer(first)) == SoundSteps())
    #expect(ask.standing == .starting)
    _ = ask.take(.noAnswer(second))
    #expect(ask.standing == .unavailable)
  }

  @Test("once the link's datagrams end, what was asked stops and a press is unavailable at once")
  func unheard() throws {
    var ask = SoundAsk()
    _ = ask.take(.welcomed)
    _ = ask.take(.pressed(true))
    let steps = ask.take(.unheard)
    #expect(steps.silence)
    #expect(ask.standing == .unavailable)
    #expect(ask.take(.pressed(true)).send.isEmpty)
    #expect(ask.standing == .unavailable)
  }
}
