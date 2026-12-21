import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost
@testable import EchoViewer

// A press marks the output as it is made, not when the session takes it in, and the output it marked is read as the
// press goes on, never a notice of its going.
extension SoundTests {
  @Test("headphones out after a press, before the session took it in, stop it; a press on the speaker then plays")
  func outputLostBeforePressTaken() async throws {
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    // The first speaker is held as it opens, so the session takes in nothing meanwhile.
    let (entered, release) = speaker.holdOpening()
    let session = session(speaker, states: states)
    defer { release.finish() }
    await withSoundSession(session, from: mac, states: states) {
      session.wantSound(true)
      for await _ in entered {
        break
      }
      // Stopped and pressed again on the headphones, which go before the session takes the press in.
      session.wantSound(false)
      session.wantSound(true)
      speaker.headphonesOut()
      release.finish()
      await eventually {
        Self.sound(states) == .off && speaker.counts.withLock { $0.opened == 2 && $0.stopped == 2 }
      }
      // Pressed now, on the speaker that took over, it plays. A ready the viewer sent for the press stopped above goes
      // before this press on the control lane, and the Mac takes them in turn: had that one started the Mac, this one
      // would be its second start.
      session.wantSound(true)
      await eventually { Self.sound(states) == .on }
      #expect(mac.started.withLock { $0 } == 1)
    }
  }

  // Plays a press on output 1, has the speaker follow output 2 while 1 stays, then changes the network, holding the
  // new speaker as it opens while `meanwhile` changes the outputs; says whether the press plays on after.
  private func followedThenRerouted(_ meanwhile: @escaping @Sendable (Speaker) -> Void) async throws -> Bool {
    let (speaker, mac, states) = (Speaker(), Mac(), Recorder<ViewerState>())
    let session = session(speaker, states: states)
    return await withSoundSession(session, from: mac, states: states) {
      session.wantSound(true)
      await eventually { Self.sound(states) == .on }
      speaker.follow(to: 2)
      let (entered, release) = speaker.holdOpening()
      defer { release.finish() }
      session.soundNetwork(SoundNetwork(metered: true))
      for await _ in entered {
        break
      }
      meanwhile(speaker)
      release.finish()
      await eventually {
        mac.started.withLock { $0 } == 2 || speaker.counts.withLock { $0.stopped } == 2 && Self.sound(states) == .off
      }
      return mac.started.withLock { $0 } == 2
    }
  }

  @Test("headphones the speaker followed to, out before a change of network's new speaker opens, stop the press")
  func followedOutputLost() async throws {
    #expect(try await !followedThenRerouted { $0.remove(2, defaultTo: 1) })
  }

  @Test("the output the press began on going after the speaker followed another never stops the press there")
  func firstOutputLostAfterFollowing() async throws {
    #expect(try await followedThenRerouted { $0.remove(1, defaultTo: 2) })
  }
}
