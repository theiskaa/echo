#if DEBUG
  import Darwin
  import EchoWire
  import Foundation
  import Synchronization

  @testable import EchoHost
  @testable import EchoViewer

  /// The bench's sound: a made-up Mac that plays a music-like signal of a few tones, handed over as ScreenCaptureKit
  /// does, 1,024 frames at a time on its own clock, through the real cutter and Apple's Opus; and a made-up device
  /// speaker that asks for its I/O buffer's frames on its own clock, through the speaker's own feed, and keeps what it
  /// played, the left channel. Nothing plays on this Mac's speakers. What was heard between the run's start and end is
  /// read for gaps and clicks, and every I/O buffer handed over later than its moment is counted.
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
      /// I/O buffers the speaker got later than their moment.
      var missed = 0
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
    private let missed = Mutex(0)
    // Where in what was heard the run started and ended.
    private let marks = Mutex<(start: Int?, end: Int?)>((nil, nil))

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

    /// Marks the run's start, once sound plays: what was heard before is not read.
    func begin() {
      let count = heard.withLock { $0.count }
      marks.withLock { $0.start = count }
    }

    /// Keeps the hearing's counts as the run ends, and marks its end.
    func keep(_ counts: SoundCounts?) {
      let count = heard.withLock { $0.count }
      marks.withLock { $0.end = count }
      self.counts.withLock { $0 = counts }
    }

    /// What was heard between the run's start and end; a silence still going at the end counts as a gap too.
    func outcome() -> Heard {
      let (start, end) = marks.withLock { ($0.start ?? 0, $0.end) }
      let all = heard.withLock { $0 }
      let samples = Array(all[min(start, all.count)..<min(end ?? all.count, all.count)])
      var outcome = Heard(counts: counts.withLock { $0 })
      outcome.missed = missed.withLock { $0 }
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
      if zeros >= 48 {
        outcome.gaps += 1
        outcome.gapMilliseconds += Double(zeros) / 48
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

    // Asks for the I/O buffer's frames on the speaker's own clock through the speaker's own feed, keeping the left
    // channel of what it played, and counts each buffer handed over after its moment.
    private func speak(channels: Int, pull: @escaping SoundOutput.Pull) {
      let feed = SoundFeed(channels: channels, pull: pull)
      let period = Double(ioFrames) / Double(SoundProfile.sampleRate) * 1e9
      let start = Self.now()
      var count = 0
      while speaking.withLock({ $0 }) {
        var played: [Float] = []
        feed.render(ioFrames) { samples, _, frames in
          played += stride(from: 0, to: frames * channels, by: channels)
            .map { samples[$0] }
        }
        heard.withLock { $0 += played }
        count += 1
        let moment = start + UInt64(Double(count) * period)
        if Self.now() > moment {
          missed.withLock { $0 += 1 }
        }
        Self.sleep(until: moment)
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
