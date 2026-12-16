#if DEBUG
  import AVFAudio
  import Foundation
  import Synchronization

  /// A debug build's check of this device's speaker alone, silent: a steady tone fed to it on its own clock, with no
  /// network and no decoder, and what it played read back for gaps and clicks. Whatever it finds is the speaker's own
  /// doing. Only a made-up tone is ever played, and only its counts are kept.
  public enum SpeakerProbe {
    private struct Heard {
      var frames = 0
      var gaps = 0
      var gapFrames = 0
      var clicks = 0
      var zeros = 0
      var last: Float?
      var buffers = 0
      var largestBuffer = 0
    }

    private struct Pulls {
      var count = 0
      var frame = 0
      var last: UInt64?
      var longest: UInt64 = 0
    }

    // The tone: 440 Hz at a fifth of full scale, whose own largest step is about 0.0115.
    private static let level = 0.2
    private static let pitch = 440.0
    private static let clickStep: Float = 0.023

    /// Plays the tone silently for `seconds` and says what the speaker made of it.
    ///
    /// - Parameters:
    ///   - seconds: How long.
    ///   - session: The audio session the app's speakers share.
    /// - Returns: One line of counts.
    public static func run(for seconds: Int, sharing session: SpeakerSession) async -> String {
      let pulls = Mutex(Pulls())
      let heard = Mutex(Heard())
      let rate = Double(48_000)
      let pull: SoundOutput.Pull = { chunk, frames in
        let now = DispatchTime.now().uptimeNanoseconds
        let first = pulls.withLock { pulls in
          if let last = pulls.last {
            pulls.longest = max(pulls.longest, now - last)
          }
          pulls.last = now
          pulls.count += 1
          defer { pulls.frame += frames }
          return pulls.frame
        }
        for frame in 0..<frames {
          let value = Float(level * sin(2 * Double.pi * pitch * Double(first + frame) / rate))
          chunk[frame * 2] = value
          chunk[frame * 2 + 1] = value
        }
      }
      guard let speaker = SoundSpeaker(channels: 2, pull: pull, session: session, ended: {}) else {
        return "Speaker probe: no speaker"
      }
      await speaker.probe { buffer in
        heard.withLock { Self.read(buffer, into: &$0) }
      }
      guard await speaker.start() else {
        return "Speaker probe: the speaker didn't start"
      }
      let began = ContinuousClock.now
      try? await Task.sleep(for: .seconds(seconds))
      // Read while the session still runs as it played.
      let device = Self.device()
      let played = Int((ContinuousClock.now - began) / .milliseconds(1))
      await speaker.stop()
      let (made, asked) = (heard.withLock { $0 }, pulls.withLock { $0 })
      return
        "Speaker probe: \(device); \(made.frames / 48) ms heard of \(played) ms in \(made.buffers) buffers of up to "
        + "\(made.largestBuffer); \(made.gaps) gaps (\(made.gapFrames / 48) ms), \(made.clicks) clicks; "
        + "\(asked.count) pulls, longest between two \(asked.longest / 1_000_000) ms"
    }

    // What the device's audio runs at.
    private static func device() -> String {
      #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        let io = Int(session.ioBufferDuration * 1_000 + 0.5)
        let latency = Int(session.outputLatency * 1_000 + 0.5)
        return "output \(Int(session.sampleRate)) Hz, I/O \(io) ms, latency \(latency) ms"
      #else
        return "macOS"
      #endif
    }

    // Reads one buffer's first channel on from the last: silences of a millisecond or more, and steps larger than the
    // tone makes.
    private static func read(_ buffer: AVAudioPCMBuffer, into heard: inout Heard) {
      let samples = SoundSpeaker.firstChannel(of: buffer)
      heard.buffers += 1
      heard.largestBuffer = max(heard.largestBuffer, samples.count)
      for value in samples {
        // Counted only once the tone first sounds.
        guard heard.last != nil || value != 0 else {
          continue
        }
        heard.frames += 1
        if value == 0 {
          heard.zeros += 1
        } else {
          if heard.zeros >= 48 {
            heard.gaps += 1
            heard.gapFrames += heard.zeros
          }
          heard.zeros = 0
        }
        if let last = heard.last, abs(value - last) > clickStep {
          heard.clicks += 1
        }
        heard.last = value
      }
    }
  }
#endif
