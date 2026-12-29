import Foundation
import Synchronization
import Testing
import os

@testable import EchoViewer

/// The audio session the app's speakers and its microphone share, with holders that overlap as a replaced one's stop
/// comes late: what is turned on and off, in order, and who holds it.
struct SpeakerSessionTests {
  private enum Call: Equatable {
    case prepare
    case prepareToListen
    case activate
    case deactivate
  }

  private struct Failed: Error {}

  // A session switch that records each call, and fails the calls a test names.
  private final class Recorder: Sendable {
    let calls = Mutex<[Call]>([])
    let failing = Mutex<Set<Call>>([])

    var switching: SpeakerSession.Switch {
      SpeakerSession.Switch(
        prepare: { try self.record(.prepare) },
        prepareToListen: { try self.record(.prepareToListen) },
        activate: { try self.record(.activate) },
        deactivate: { try self.record(.deactivate) }
      )
    }

    // The calls since the last asked for.
    func taken() -> [Call] {
      calls.withLock { calls in
        defer { calls = [] }
        return calls
      }
    }

    private func record(_ call: Call) throws {
      calls.withLock { $0.append(call) }
      if failing.withLock({ $0.contains(call) }) {
        throw Failed()
      }
    }
  }

  // A speaker, or what has the microphone open, as the session tells them apart.
  private final class Speaker: Sendable {
    var id: ObjectIdentifier {
      ObjectIdentifier(self)
    }
  }

  @Test("a speaker sets the session up and turns it on, and its stop turns it off once")
  func takeAndLetGo() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let speaker = Speaker()
    try session.take(for: speaker.id)
    #expect(recorder.taken() == [.prepare, .activate])
    session.letGo(for: speaker.id)
    #expect(recorder.taken() == [.deactivate])
    session.letGo(for: speaker.id)
    #expect(recorder.taken().isEmpty)
  }

  @Test("a replaced speaker's late stop leaves its replacement playing, and the replacement's stop turns it off")
  func lateStopOfReplaced() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (first, second) = (Speaker(), Speaker())
    try session.take(for: first.id)
    try session.take(for: second.id)
    #expect(recorder.taken() == [.prepare, .activate, .prepare, .activate])
    session.letGo(for: first.id)
    #expect(recorder.taken().isEmpty)
    session.letGo(for: second.id)
    #expect(recorder.taken() == [.deactivate])
  }

  @Test("a speaker whose session wouldn't turn on still holds it, so its stop turns it off")
  func activationFails() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let speaker = Speaker()
    recorder.failing.withLock { $0 = [.activate] }
    #expect(throws: Failed.self) { try session.take(for: speaker.id) }
    #expect(recorder.taken() == [.prepare, .activate])
    session.letGo(for: speaker.id)
    #expect(recorder.taken() == [.deactivate])
  }

  @Test("a speaker whose session couldn't be set up never holds it, so its stop leaves the one holding it playing")
  func preparationFails() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (playing, failing) = (Speaker(), Speaker())
    try session.take(for: playing.id)
    recorder.failing.withLock { $0 = [.prepare] }
    #expect(throws: Failed.self) { try session.take(for: failing.id) }
    #expect(recorder.taken() == [.prepare, .activate, .prepare])
    session.letGo(for: failing.id)
    #expect(recorder.taken().isEmpty)
    session.letGo(for: playing.id)
    #expect(recorder.taken() == [.deactivate])
  }

  @Test(
    "a speaker ended by an interruption or a change of route lets the session go, and a new one turns it on again"
  )
  func endedThenReopened() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (ended, reopened) = (Speaker(), Speaker())
    try session.take(for: ended.id)
    session.letGo(for: ended.id)
    #expect(recorder.taken() == [.prepare, .activate, .deactivate])
    try session.take(for: reopened.id)
    #expect(recorder.taken() == [.prepare, .activate])
    session.letGo(for: ended.id)
    #expect(recorder.taken().isEmpty)
  }

  @Test("a session that won't turn off is let go all the same, so a later stop of the same speaker does nothing")
  func deactivationFails() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let speaker = Speaker()
    try session.take(for: speaker.id)
    recorder.failing.withLock { $0 = [.deactivate] }
    session.letGo(for: speaker.id)
    #expect(recorder.taken() == [.prepare, .activate, .deactivate])
    session.letGo(for: speaker.id)
    #expect(recorder.taken().isEmpty)
  }

  @Test("while the microphone is open no speaker takes the session, and once it is let go one can")
  func microphoneKeepsSpeakersOut() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (microphone, speaker) = (Speaker(), Speaker())
    try session.listen(for: microphone.id)
    #expect(throws: SpeakerSession.MicrophoneOpen.self) { try session.take(for: speaker.id) }
    session.letGo(for: speaker.id)
    #expect(recorder.taken() == [.prepareToListen, .activate])
    session.letGo(for: microphone.id)
    try session.take(for: speaker.id)
    #expect(recorder.taken() == [.deactivate, .prepare, .activate])
  }

  @Test("the microphone opens in a playing speaker's place, whose late stop leaves it open")
  func microphoneReplacesSpeaker() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (speaker, microphone) = (Speaker(), Speaker())
    try session.take(for: speaker.id)
    try session.listen(for: microphone.id)
    session.letGo(for: speaker.id)
    #expect(recorder.taken() == [.prepare, .activate, .prepareToListen, .activate])
  }

  @Test("a microphone that a call keeps shut still lets the session go, so sound can play again")
  func microphoneRefused() throws {
    let recorder = Recorder()
    let session = SpeakerSession(switching: recorder.switching, center: NotificationCenter())
    let (microphone, speaker) = (Speaker(), Speaker())
    recorder.failing.withLock { $0 = [.activate] }
    #expect(throws: Failed.self) { try session.listen(for: microphone.id) }
    session.letGo(for: microphone.id)
    recorder.failing.withLock { $0 = [] }
    try session.take(for: speaker.id)
    #expect(recorder.taken() == [.prepareToListen, .activate, .deactivate, .prepare, .activate])
  }

  @Test("each time the output goes away it is counted, whether or not a speaker holds the session")
  func lossesCounted() {
    let session = SpeakerSession(switching: Recorder().switching, center: NotificationCenter())
    #expect(session.losses == 0)
    session.outputLost()
    session.outputLost()
    #expect(session.losses == 2)
  }

  @Test("what the session watches the output by goes with it, so a session made and dropped leaves no watch behind")
  func watchesRemoved() {
    let name = Notification.Name("SpeakerSessionTests.\(UUID())")
    let center = NotificationCenter()
    let heard = OSAllocatedUnfairLock(initialState: 0)
    do {
      let session = SpeakerSession(switching: Recorder().switching, center: center)
      session.countLosses { center, lost in
        [
          center.addObserver(forName: name, object: nil, queue: nil) { _ in
            lost()
            heard.withLock { $0 += 1 }
          }
        ]
      }
      center.post(name: name, object: nil)
      #expect(heard.withLock { $0 } == 1)
      #expect(session.losses == 1)
    }
    center.post(name: name, object: nil)
    #expect(heard.withLock { $0 } == 1)
  }
}
