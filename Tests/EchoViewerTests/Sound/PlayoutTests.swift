import Foundation
import Testing

@testable import EchoViewer

/// Playout measured with generated tones: what is heard at a gap, an underrun and a trim, how far behind it runs, and
/// how it follows a sender whose clock runs fast or slow.
struct PlayoutTests {
  // A 440 Hz tone of `frames`, mono, from frame `from`, at an amplitude of a half.
  private static func tone(_ frames: Int, from: Int = 0) -> [Float] {
    let frames = from..<(from + frames)
    return frames.map { Float(0.5 * sin(Double($0) * 2 * Double.pi * 440 / 48_000)) }
  }

  // The largest step between two samples in a row: a click shows as a step far larger than the tone's own.
  private static func largestStep(_ samples: [Float]) -> Float {
    zip(samples, samples.dropFirst())
      .map { abs($1 - $0) }
      .max() ?? 0
  }

  // The tone's own largest step: 2π · 440 / 48 000 · 0.5.
  private static let toneStep = Float(2 * Double.pi * 440 / 48_000 * 0.5)

  // One period of a 375 Hz tone at a half, exactly 128 frames, so a long tone is read, not worked out.
  private static let period: [Float] = {
    let frames = 0..<128
    return frames.map { Float(0.5 * sin(Double($0) * 2 * Double.pi / 128)) }
  }()
  private static let periodStep = Float(2 * Double.pi / 128 * 0.5)

  private static func pull(_ playout: inout Playout, chunks: Int, frames: Int = 480) -> [Float] {
    var heard: [Float] = []
    var chunk = [Float](repeating: 0, count: frames)
    for _ in 0..<chunks {
      playout.pull(into: &chunk)
      heard += chunk
    }
    return heard
  }

  @Test("nothing plays until the target waits, then sound fades in, every sample the tone's")
  func startsAtTarget() {
    var playout = Playout(channels: 1, target: 1_920, most: 3_840)
    playout.push(Self.tone(1_440))
    #expect(
      Self.pull(&playout, chunks: 1)
        .allSatisfy { $0 == 0 }
    )
    playout.push(Self.tone(1_440, from: 1_440))
    let heard = Self.pull(&playout, chunks: 4)
    #expect(heard.contains { $0 != 0 })
    #expect(Self.largestStep(heard) <= Self.toneStep * 1.05)
  }

  @Test("a missing packet costs its time in silence, faded both ways, never a click")
  func gapIsFaded() {
    var playout = Playout(channels: 1, target: 960, most: 3_840)
    playout.push(Self.tone(960))
    playout.gap(480)
    playout.push(Self.tone(960, from: 1_440))
    let heard = Self.pull(&playout, chunks: 5)
    #expect(playout.counts.concealed == 480)
    #expect(heard.count == 2_400)
    #expect(Self.largestStep(heard) <= Self.toneStep * 1.05)
  }

  @Test("running dry fades out what is left and waits for the target again, never a click")
  func underrunIsFaded() {
    var playout = Playout(channels: 1, target: 960, most: 3_840)
    playout.push(Self.tone(1_200))
    let heard = Self.pull(&playout, chunks: 4)
    #expect(playout.counts.underruns == 1)
    #expect(Self.largestStep(heard) <= Self.toneStep * 1.05)
    playout.push(Self.tone(480, from: 1_200))
    #expect(
      Self.pull(&playout, chunks: 1)
        .allSatisfy { $0 == 0 }
    )
  }

  @Test("past the most it drops the oldest down to the target, crossfaded, so what plays is the freshest")
  func trimsTheOldest() {
    var playout = Playout(channels: 1, target: 960, most: 1_920)
    playout.push(Self.tone(1_920))
    _ = Self.pull(&playout, chunks: 1)
    // A burst of the next 40 ms, marked by being twice as loud, puts it past the most.
    playout.push(
      Self.tone(1_920, from: 1_920)
        .map { $0 * 2 }
    )
    #expect(playout.level == 960)
    #expect(playout.counts.trimmed > 0)
    let heard = Self.pull(&playout, chunks: 1)
    #expect(Self.largestStep(heard) <= Self.toneStep * 2 * 1.1)
    // What plays after the crossfade is the burst's own end, the freshest.
    let end = heard.suffix(240)
    #expect(end.contains { abs($0) > 0.6 })
  }

  @Test("a quiet mark fades out the sound's end, which plays out, and the next sound fades in")
  func quietEnds() {
    var playout = Playout(channels: 1, target: 480, most: 3_840)
    playout.push(Self.tone(960))
    playout.end()
    playout.push(Self.tone(960, from: 4_000))
    let heard = Self.pull(&playout, chunks: 4)
    #expect(Self.largestStep(heard) <= Self.toneStep * 1.05)
  }

  @Test("a sender 500 ppm fast or slow over two minutes keeps what waits near the target, inaudibly")
  func followsDrift() {
    for drift in [0.000_5, -0.000_5] {
      var playout = Playout(channels: 1, target: 1_920, most: 3_840)
      var sent = 0.0
      var made = 0
      var largest = 0
      var lowest = Int.max
      var previous: Float?
      var chunk = [Float](repeating: 0, count: 480)
      var worstStep: Float = 0
      // Two minutes of 10 ms chunks: the sender makes 480 · (1 + drift) frames in each.
      for tick in 0..<12_000 {
        sent += 480 * (1 + drift)
        let due = Int(sent) - made
        let frames = made..<(made + due)
        playout.push(frames.map { Self.period[$0 % 128] })
        made += due
        playout.pull(into: &chunk)
        if tick > 100 {
          largest = max(largest, playout.level)
          lowest = min(lowest, playout.level)
          if let previous {
            worstStep = max(worstStep, abs(chunk[0] - previous))
          }
          worstStep = max(worstStep, Self.largestStep(chunk))
        }
        previous = chunk.last
      }
      #expect(playout.counts.underruns == 0)
      #expect(playout.counts.trimmed == 0)
      #expect(largest <= 1_920 + 960)
      #expect(lowest >= 960 - 480)
      #expect(worstStep <= Self.periodStep * 1.05)
    }
  }

  @Test("following a slow clock never reads past the sound waiting, in mono or stereo, however the arrivals fall")
  func slowClockStaysInBounds() {
    for channels in [1, 2] {
      var playout = Playout(channels: channels, target: 1_920, most: 3_840)
      var chunk = [Float](repeating: 0, count: 480 * channels)
      playout.push([Float](repeating: 0.1, count: 360 * channels))
      // Arrivals skip a few ticks, so the level sinks and it plays slower, with a read left part way between frames.
      for tick in 1..<400 {
        if ![5, 6, 356, 357].contains(tick) {
          playout.push([Float](repeating: 0.1, count: 480 * channels))
        }
        playout.pull(into: &chunk)
        #expect(chunk.allSatisfy { $0.isFinite && abs($0) <= 0.1 })
      }
    }
  }

  @Test("a short sound that ended plays out whole though less than the target waits, and isn't an underrun")
  func shortSoundPlaysOut() {
    var playout = Playout(channels: 1, target: 1_920, most: 3_840)
    playout.push(Self.tone(840))
    playout.end()
    let heard = Self.pull(&playout, chunks: 3)
    let (sound, after) = (heard.prefix(840), heard.dropFirst(960))
    #expect(sound.contains { $0 != 0 })
    #expect(after.allSatisfy { $0 == 0 })
    #expect(playout.counts.underruns == 0)
    #expect(playout.level == 0)
  }

  @Test("a new aim moves the target and lets twice it wait, and sound that ran dry starts again only at the new one")
  func aim() {
    var playout = Playout(channels: 1, target: 2_880, most: 5_760)
    playout.aim(4_800)
    #expect(playout.target == 4_800)
    #expect(playout.most == 9_600)
    playout.push(Self.tone(3_000))
    // 3,000 frames wait, short of the new aim: nothing plays yet.
    #expect(
      Self.pull(&playout, chunks: 1)
        .allSatisfy { $0 == 0 }
    )
    playout.push(Self.tone(1_800, from: 3_000))
    #expect(
      Self.pull(&playout, chunks: 1)
        .contains { $0 != 0 }
    )
  }

  @Test("a target raised past what waits while it plays fast stops it speeding up, so nothing more drains")
  func raisedWhileSteering() {
    var playout = Playout(channels: 1, target: 2_880, most: 20_000)
    playout.push(Self.tone(4_800))
    var chunk = [Float](repeating: 0, count: 480)
    var from = 4_800
    // Long enough for its smoothed level to settle 40 ms above the target, so it plays a little fast.
    for _ in 0..<400 {
      playout.push(Self.tone(480, from: from))
      from += 480
      playout.pull(into: &chunk)
    }
    playout.aim(playout.level + 1_200)
    let before = playout.level
    for _ in 0..<300 {
      playout.push(Self.tone(480, from: from))
      from += 480
      playout.pull(into: &chunk)
    }
    #expect(playout.level >= before)
  }

  @Test("a lower aim never cuts what already waits")
  func lowerAimKeeps() {
    var playout = Playout(channels: 1, target: 7_200, most: 14_400)
    playout.push(Self.tone(12_000))
    playout.aim(2_880)
    playout.push(Self.tone(480, from: 12_000))
    #expect(playout.counts.trimmed == 0)
    #expect(playout.level == 12_480)
  }
}
