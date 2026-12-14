import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

struct HearingTests {
  // A speaker the test plays a chunk at a time, counting the frames of sound, not silence, it played.
  private final class Speaker: Sendable {
    let counts = Mutex((opened: 0, sounding: 0, stopped: 0))
    private let pulling = Mutex<SoundOutput.Pull?>(nil)

    var output: SoundOutput {
      SoundOutput { _, pull, _ in
        self.counts.withLock { $0.opened += 1 }
        self.pulling.withLock { $0 = pull }
        return SoundSink {
          self.pulling.withLock { $0 = nil }
          self.counts.withLock { $0.stopped += 1 }
        }
      }
    }

    // Plays chunks of 10 ms, stereo, and says how many frames of them were sound.
    @discardableResult
    func play(chunks: Int) -> Int {
      var sounding = 0
      for _ in 0..<chunks {
        guard let pull = pulling.withLock({ $0 }) else {
          return sounding
        }
        var chunk = [Float](repeating: 0, count: 960)
        pull(&chunk)
        sounding +=
          stride(from: 0, to: chunk.count, by: 2)
          .filter { chunk[$0] != 0 }
          .count
      }
      counts.withLock { $0.sounding += sounding }
      return sounding
    }
  }

  // Apple's own cookie for Opus at 48 kHz in stereo, 10 ms packets, as its encoder gives it.
  private static let cookie = Data([
    0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0xBB, 0x80, 0x00, 0x00, 0x01, 0xE0, 0xFF, 0xFF, 0xFC, 0x18, 0x00, 0x00, 0x00,
    0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  ])

  private static func datagram(_ sequence: UInt32, epoch: UInt32 = 7, opus: Data) throws -> Data {
    let packet = try #require(SoundPacket(epoch: epoch, run: 1, sequence: sequence, firstSample: 0, opus: opus))
    return packet.datagram()
  }

  @Test("a lost packet is waited for 20 ms at most, and 40 ms of 10 ms packets wait before sound starts, 60 ms of 20")
  func rules() {
    #expect(Hearing.reorderWait == .milliseconds(20))
    #expect(Hearing.target(for: .local) == 1_920)
    #expect(Hearing.target(for: .cellular) == 2_880)
    #expect(Hearing.depth(for: .local) == 3)
    #expect(Hearing.depth(for: .tailnet) == 2)
  }

  @Test("nothing is opened before a setup, and a setup that can't open the speaker isn't ready")
  func noSpeaker() async throws {
    let hearing = Hearing(output: .none)
    let setup = try #require(SoundSetup(epoch: 1, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(setup) {} == false)
  }

  @Test("silencing stops the speaker at once and takes nothing more, while a silence for another setup does nothing")
  func silence() async throws {
    let speaker = Speaker()
    let hearing = Hearing(output: speaker.output) { .zero }
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: Self.cookie))
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    hearing.silence(6)
    #expect(speaker.counts.withLock { $0.stopped } == 0)
    hearing.silence()
    await eventuallyStopped(speaker)
    hearing.take(try Self.datagram(0, opus: Data([0xF0])))
    #expect(speaker.play(chunks: 1) == 0)
  }

  private func eventuallyStopped(_ speaker: Speaker) async {
    for _ in 0..<1_000 where speaker.counts.withLock({ $0.stopped }) == 0 {
      await Task.yield()
    }
    #expect(speaker.counts.withLock { $0.stopped } == 1)
  }
}
