import EchoTestClock
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// A tone through Apple's Opus both ways, the Mac's cutter and the viewer's hearing, played by a speaker the test
/// times: it sounds only once the setup plays, a lost packet costs its time without a click, and it runs no further
/// behind than the playout lets it.
@Suite(.timeLimit(.minutes(1)))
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
        pull(&chunk, 480)
        heard += stride(from: 0, to: chunk.count, by: 2)
          .map { chunk[$0] }
      }
      return heard
    }
  }

  // A 440 Hz tone at a fifth of full scale, stereo, cut into Opus packets of a profile as the Mac would.
  private static func packets(
    _ count: Int,
    profile: SoundProfile = .local
  ) throws -> (setup: SoundSetup, datagrams: [Data]) {
    let encoder = try #require(SoundEncoder(profile: profile))
    let frames = profile.samplesPerPacket
    var cutter = SoundCutter(channels: 2, frames: frames, codec: SoundCodec(encoder))
    var tone: [Float] = []
    for frame in 0..<(frames * count) {
      let value = Float(0.2 * sin(Double(frame) * 2 * Double.pi * 440 / 48_000))
      tone += [value, value]
    }
    var numbering = SoundNumbering(epoch: 7)
    let chunks = cutter.take(tone, at: 0)
    let datagrams = chunks.compactMap { numbering.datagram(for: $0) }
    let setup = try #require(SoundSetup(epoch: 7, profile: profile, cookie: encoder.cookie))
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
    // The device's clock runs on 10 ms with each chunk, as the packets' capture times do.
    let clock = Mutex(Duration.zero)
    let hearing = Hearing(output: speaker.output, now: { clock.withLock { $0 } }, tick: ManualClock.never)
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
      clock.withLock { $0 += .milliseconds(10) }
    }
    let sounding = heard.filter { $0 != 0 }
      .count
    // 60 ms waits before it starts, and one packet's time is silent.
    #expect(sounding > 480 * 28)
    // The tone's own step is 2π · 440 / 48 000 · 0.2, about 0.0115; Opus adds a little.
    #expect(Self.largestStep(heard) < 0.03)
    await hearing.stop()
    #expect(speaker.stopped.withLock { $0 } == 1)
  }

  @Test("after one stall of the link, as much more waits, so the next stall of that length plays through")
  func stallsOnce() async throws {
    // Ten seconds of 20 ms packets, the link holding everything back for 100 ms at the third and the seventh second.
    let (setup, datagrams) = try Self.packets(500, profile: .tailnet)
    let stalls = [3_000, 7_000]
    let speaker = Speaker()
    let clock = Mutex(Duration.zero)
    let hearing = Hearing(output: speaker.output, now: { clock.withLock { $0 } }, tick: ManualClock.never)
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    var sent = 0
    for millisecond in stride(from: 0, to: 10_000, by: 10) {
      clock.withLock { $0 = .milliseconds(millisecond) }
      let held = stalls.contains { millisecond >= $0 && millisecond < $0 + 100 }
      while !held, sent < datagrams.count, sent * 20 <= millisecond {
        hearing.take(datagrams[sent])
        sent += 1
      }
      _ = speaker.play(chunks: 1)
    }
    let counts = try #require(hearing.counts)
    #expect(counts.underruns == 1)
    #expect(counts.trimmed == 0)
    await hearing.stop()
  }

  @Test("a packet missing just as the link pauses is given up 20 ms on, and nothing is waited for after it")
  func givesUpWhilePaused() async throws {
    let (setup, datagrams) = try Self.packets(40, profile: .tailnet)
    let speaker = Speaker()
    let clock = Mutex(Duration.zero)
    let hearing = Hearing(output: speaker.output, now: { clock.withLock { $0 } }, tick: ManualClock.never)
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    // The first ten arrive on time, the eleventh is lost, the twelfth arrives and then nothing for 100 ms.
    for index in 0..<12 where index != 10 {
      clock.withLock { $0 = .milliseconds(index * 20) }
      hearing.take(datagrams[index])
    }
    for millisecond in stride(from: 240, to: 340, by: 10) {
      clock.withLock { $0 = .milliseconds(millisecond) }
      hearing.due(7)
    }
    #expect(hearing.due(7) == nil)
    let counts = try #require(hearing.counts)
    #expect(counts.concealed == 20)
    await hearing.stop()
  }

  @Test("the setup's own wait gives up each packet missing as the link pauses at its deadline, and not before")
  func givesUpAtTheDeadline() async throws {
    let (setup, datagrams) = try Self.packets(40)
    let speaker = Speaker()
    let clock = ManualClock()
    let start = clock.now
    let hearing = Hearing(
      output: speaker.output,
      now: { start.duration(to: clock.now) },
      tick: { try await clock.sleep(for: $0) }
    )
    #expect(await hearing.prepare(setup) {})
    #expect(hearing.play(7))
    // The first ten arrive on time, a packet each 10 ms.
    for datagram in datagrams[..<10] {
      hearing.take(datagram)
      clock.advance(by: .milliseconds(10))
    }
    // The eleventh is only late: the twelfth, at 118 ms, starts the wait for it, and it comes at 122 ms.
    clock.advance(by: .milliseconds(18))
    hearing.take(datagrams[11])
    await clock.until(asleep: .milliseconds(20))
    clock.advance(by: .milliseconds(4))
    hearing.take(datagrams[10])
    // The thirteenth and the fifteenth are lost: the one after each comes at 125 and at 130 ms, then nothing.
    clock.advance(by: .milliseconds(3))
    hearing.take(datagrams[13])
    clock.advance(by: .milliseconds(5))
    hearing.take(datagrams[15])
    clock.advance(by: .milliseconds(8))
    await clock.until(asleep: .milliseconds(7))
    clock.advance(by: .milliseconds(6))
    #expect(clock.sleeping == 1)
    #expect(try #require(hearing.counts).concealed == 0)
    clock.advance(by: .milliseconds(1))
    await clock.until(asleep: .milliseconds(5))
    #expect(try #require(hearing.counts).concealed == 10)
    hearing.silence()
    #expect(clock.sleeping == 0)
    await hearing.stop()
    #expect(speaker.stopped.withLock { $0 } == 1)
  }
}
