import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// A tone through Apple's Opus both ways, the Mac's cutter and the viewer's hearing, played by a speaker the test
/// times: it sounds only once the setup plays, a lost packet costs its time without a click, and it runs no further
/// behind than the playout lets it.
struct HearingPlaybackTests {
  private final class Speaker: Sendable {
    let pulling = Mutex<SoundOutput.Pull?>(nil)
    let stopped = Mutex(0)

    var output: SoundOutput {
      SoundOutput { _, pull, _ in
        self.pulling.withLock { $0 = pull }
        return SoundSink {
          self.pulling.withLock { $0 = nil }
          self.stopped.withLock { $0 += 1 }
        }
      }
    }

    // The left channel of `chunks` chunks of 10 ms, stereo.
    func play(chunks: Int) -> [Float] {
      var heard: [Float] = []
      for _ in 0..<chunks {
        guard let pull = pulling.withLock({ $0 }) else {
          return heard
        }
        var chunk = [Float](repeating: 0, count: 960)
        pull(&chunk)
        heard += stride(from: 0, to: chunk.count, by: 2)
          .map { chunk[$0] }
      }
      return heard
    }
  }

  // A 440 Hz tone at a fifth of full scale, stereo, cut into Opus packets as the Mac would.
  private static func packets(_ count: Int) throws -> (setup: SoundSetup, datagrams: [Data]) {
    let encoder = try #require(SoundEncoder(profile: .local))
    var cutter = SoundCutter(channels: 2, frames: 480)
    var tone: [Float] = []
    for frame in 0..<(480 * count) {
      let value = Float(0.2 * sin(Double(frame) * 2 * Double.pi * 440 / 48_000))
      tone += [value, value]
    }
    var numbering = SoundNumbering(epoch: 7)
    let chunks = cutter.take(tone, at: 0, codec: encoder)
    let datagrams = chunks.compactMap { numbering.datagram(for: $0) }
    let setup = try #require(SoundSetup(epoch: 7, profile: .local, cookie: encoder.cookie))
    return (setup, datagrams)
  }

  private static func largestStep(_ samples: [Float]) -> Float {
    zip(samples, samples.dropFirst())
      .map { abs($1 - $0) }
      .max() ?? 0
  }

  @Test("nothing sounds before the setup plays; then the tone does, and a lost packet's time is silent, not a click")
  func playsTheTone() async throws {
    let (setup, datagrams) = try Self.packets(40)
    let speaker = Speaker()
    let hearing = Hearing(output: speaker.output) { .zero }
    #expect(await hearing.prepare(setup) {})
    hearing.take(datagrams[0])
    #expect(
      speaker.play(chunks: 6)
        .allSatisfy { $0 == 0 }
    )
    #expect(hearing.play(7))
    // A packet arrives as each chunk plays, the twentieth lost, as a speaker and a sender on the same clock would.
    var heard: [Float] = []
    for (index, datagram) in datagrams.enumerated() {
      if index != 20 {
        hearing.take(datagram)
      }
      heard += speaker.play(chunks: 1)
    }
    let sounding = heard.filter { $0 != 0 }
      .count
    #expect(sounding > 480 * 30)
    // The tone's own step is 2π · 440 / 48 000 · 0.2, about 0.0115; Opus adds a little.
    #expect(Self.largestStep(heard) < 0.03)
    await hearing.stop()
    #expect(speaker.stopped.withLock { $0 } == 1)
  }
}
