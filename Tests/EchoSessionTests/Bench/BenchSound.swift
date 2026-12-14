#if DEBUG
  import Darwin
  import EchoWire
  import Foundation
  import Synchronization

  @testable import EchoHost
  @testable import EchoViewer

  /// The bench's sound: a made-up Mac that plays a music-like signal of a few tones, handed over as ScreenCaptureKit
  /// does, 1,024 frames at a time on its own clock, through the real cutter and Apple's Opus; and a made-up device
  /// speaker that asks for its I/O buffer's frames on its own clock and keeps what it played, the left channel. Nothing
  /// plays on this Mac's speakers. What was heard is read for gaps and clicks.
  final class BenchSound: Sendable {
    /// What was heard, read from the speaker's recording and the hearing's counts.
    struct Heard: Sendable {
      /// Seconds heard from the first sound.
      var seconds = 0.0
      /// Silences of a millisecond or more after the first sound.
      var gaps = 0
      /// Their length together, in milliseconds.
      var gapMilliseconds = 0.0
      /// Steps between two samples more than twice the signal's own largest.
      var clicks = 0
      /// The hearing's own counts at the end.
      var counts: SoundCounts?
    }

    /// Frames the made-up Mac hands over at a time, as ScreenCaptureKit does.
    static let captureFrames = 1_024
    /// The signal's own largest step between two samples, worked out once.
    static let ownStep: Float = {
      var largest: Float = 0
      var last = signal(0)
      for frame in 1..<(48_000 * 2) {
        let value = signal(frame)
        largest = max(largest, abs(value - last))
        last = value
      }
      return largest
    }()

    /// Frames the speaker asks for at a time.
    let ioFrames: Int
    private let heard = Mutex<[Float]>([])
    private let capturing = Mutex(false)
    private let speaking = Mutex(false)
    private let counts = Mutex<SoundCounts?>(nil)

    /// A bench sound whose speaker asks for `ioFrames` at a time: 1,024 as an iPad's, unless said.
    init(ioFrames: Int = 1_024) {
      self.ioFrames = ioFrames
      heard.withLock { $0.reserveCapacity(48_000 * 180) }
    }

    /// A few tones of a chord, swelling slowly, never silent: what a piece of music does to the codec and the queue.
    static func signal(_ frame: Int) -> Float {
      let time = Double(frame) / Double(SoundProfile.sampleRate)
      let swell = 0.7 + 0.3 * sin(2 * Double.pi * 0.5 * time)
      let tones = [(220.0, 0.12), (277.2, 0.08), (329.6, 0.06), (440.0, 0.04)]
      let sum = tones.reduce(0.0) { $0 + $1.1 * sin(2 * Double.pi * $1.0 * time) }
      return Float(0.05 + swell * sum)
    }

    /// The made-up Mac's sound.
    var sounding: Sounding {
      Sounding(prepare: { profile, carry, _ in
        guard let encoder = SoundEncoder(profile: profile) else {
          return nil
        }
        let held = Mutex((cutter: SoundCutter(channels: encoder.channels, frames: encoder.frames), encoder: encoder))
        let channels = encoder.channels
        return Listening(
          cookie: encoder.cookie,
          start: { stands in
            guard stands() else {
              return false
            }
            self.capturing.withLock { $0 = true }
            let thread = Thread { [self] in
              self.capture(channels: channels) { samples, at in
                let chunks = held.withLock { $0.cutter.take(samples, at: at, codec: $0.encoder) }
                if !chunks.isEmpty {
                  carry(chunks)
                }
              }
            }
            thread.qualityOfService = .userInteractive
            thread.start()
            return true
          },
          stop: { self.capturing.withLock { $0 = false } }
        )
      })
    }

    /// The made-up device's speaker.
    var output: SoundOutput {
      SoundOutput { channels, pull, _ in
        self.speaking.withLock { $0 = true }
        let thread = Thread { [self] in self.speak(channels: channels, pull: pull) }
        thread.qualityOfService = .userInteractive
        thread.start()
        return SoundSink { self.speaking.withLock { $0 = false } }
      }
    }

    /// Keeps the hearing's counts as the run ends.
    func keep(_ counts: SoundCounts?) {
      self.counts.withLock { $0 = counts }
    }

    /// What was heard.
    func outcome() -> Heard {
      let samples = heard.withLock { $0 }
      var outcome = Heard(counts: counts.withLock { $0 })
      guard let first = samples.firstIndex(where: { $0 != 0 }) else {
        return outcome
      }
      let limit = 2 * Self.ownStep
      var zeros = 0
      for index in first..<samples.count {
        if samples[index] == 0 {
          zeros += 1
        } else {
          if zeros >= 48 {
            outcome.gaps += 1
            outcome.gapMilliseconds += Double(zeros) / 48
          }
          zeros = 0
        }
        if index > first, abs(samples[index] - samples[index - 1]) > limit {
          outcome.clicks += 1
        }
      }
      outcome.seconds = Double(samples.count - first) / Double(SoundProfile.sampleRate)
      return outcome
    }

    // Hands over the signal 1,024 frames at a time, each on its moment, timed as ScreenCaptureKit times it.
    private func capture(channels: Int, hand: ([Float], UInt64) -> Void) {
      let period = Double(Self.captureFrames) / Double(SoundProfile.sampleRate) * 1e9
      let start = Self.now()
      var frame = 0
      var count = 0
      while capturing.withLock({ $0 }) {
        var samples = [Float](repeating: 0, count: Self.captureFrames * channels)
        for index in 0..<Self.captureFrames {
          let value = Self.signal(frame + index)
          for channel in 0..<channels {
            samples[index * channels + channel] = value
          }
        }
        let at = UInt64(Double(frame) / Double(SoundProfile.sampleRate) * 1e9)
        hand(samples, at)
        frame += Self.captureFrames
        count += 1
        Self.sleep(until: start + UInt64(Double(count) * period))
      }
    }

    // Asks for the I/O buffer's frames on the speaker's own clock, ten milliseconds' chunk at a time as the hearing
    // fills them, keeping the left channel of what it played.
    private func speak(channels: Int, pull: SoundOutput.Pull) {
      let period = Double(ioFrames) / Double(SoundProfile.sampleRate) * 1e9
      let start = Self.now()
      var chunk = [Float](repeating: 0, count: 480 * channels)
      var left: [Float] = []
      var count = 0
      while speaking.withLock({ $0 }) {
        var played: [Float] = []
        while played.count < ioFrames {
          if left.isEmpty {
            for index in chunk.indices {
              chunk[index] = 0
            }
            pull(&chunk)
            left = stride(from: 0, to: chunk.count, by: channels)
              .map { chunk[$0] }
          }
          let taken = min(ioFrames - played.count, left.count)
          played += left[0..<taken]
          left.removeFirst(taken)
        }
        heard.withLock { $0 += played }
        count += 1
        Self.sleep(until: start + UInt64(Double(count) * period))
      }
    }

    private static func now() -> UInt64 {
      clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
    }

    private static func sleep(until deadline: UInt64) {
      let now = now()
      guard deadline > now else {
        return
      }
      let wait = deadline - now
      var time = timespec(tv_sec: Int(wait / 1_000_000_000), tv_nsec: Int(wait % 1_000_000_000))
      nanosleep(&time, nil)
    }
  }
#endif
