import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

struct HearingTests {
  @Test("a lost packet is waited for at most 40 ms: four packets of 10 ms, two of 20 ms")
  func waitRule() {
    #expect(Hearing.waitAtMost == .milliseconds(40))
    #expect(Hearing.depth(for: .local) == 4)
    #expect(Hearing.depth(for: .tailnet) == 2)
    #expect(Hearing.depth(for: .lowData) == 2)
  }

  @Test("the speaker lets at most 80 ms wait to play, so sound never falls further behind")
  func speakerRule() {
    #expect(SoundSpeaker.mostWaiting == .milliseconds(80))
  }

  @Test("nothing is opened before a setup, and a setup that can't open the speaker isn't ready")
  func noSpeaker() async throws {
    let hearing = Hearing(output: .none)
    let setup = try #require(SoundSetup(epoch: 1, profile: .local, cookie: Data([1])))
    #expect(await hearing.prepare(setup) {} == false)
  }

  @Test("once set up, only the setup's packets play, and after stopping none do")
  func plays() async throws {
    let played = Mutex(0)
    let stopped = Mutex(0)
    let output = SoundOutput { _, _ in
      SoundSink(
        play: { samples in played.withLock { $0 += samples.count } },
        stop: { stopped.withLock { $0 += 1 } }
      )
    }
    let hearing = Hearing(output: output)
    // Apple's own cookie for Opus at 48 kHz in stereo, 10 ms packets, as its encoder gives it.
    let cookie = Data([
      0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0xBB, 0x80, 0x00, 0x00, 0x01, 0xE0, 0xFF, 0xFF, 0xFC, 0x18, 0x00, 0x00, 0x00,
      0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    ])
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: cookie))
    #expect(await hearing.prepare(setup) {})
    let early = try #require(SoundPacket(epoch: 7, run: 1, sequence: 0, firstSample: 0, opus: Data([0xF4])))
    await hearing.take(early.datagram())
    #expect(played.withLock { $0 } == 0)
    hearing.play(7)
    let other = try #require(
      SoundPacket(epoch: 6, run: 1, sequence: 0, firstSample: 0, opus: Data([0xFC, 0xFF, 0xFE]))
    )
    await hearing.take(other.datagram())
    #expect(played.withLock { $0 } == 0)
    // A lost packet plays as silence once the queue gives it up, whatever the decoder makes of the others.
    for sequence in [UInt32(0), 2, 3, 4, 5, 6] {
      let packet = try #require(SoundPacket(epoch: 7, run: 1, sequence: sequence, firstSample: 0, opus: Data([0xF4])))
      await hearing.take(packet.datagram())
    }
    #expect(played.withLock { $0 } > 0)
    await hearing.stop()
    #expect(stopped.withLock { $0 } == 1)
    let before = played.withLock { $0 }
    let late = try #require(SoundPacket(epoch: 7, run: 2, sequence: 0, firstSample: 0, opus: Data([0xF8])))
    await hearing.take(late.datagram())
    #expect(played.withLock { $0 } == before)
  }
}
