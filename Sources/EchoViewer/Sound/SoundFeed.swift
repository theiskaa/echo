import Synchronization

/// Hands the speaker as many frames as it asks for at a time, straight from the playout, in one pull, or in a few for
/// a speaker that asks for more than ``mostFrames``. The speaker's own thread calls it, and it holds nothing back
/// between two calls, so nothing it took plays after the sound stops. Its buffer is made once and never grows.
final class SoundFeed: Sendable {
  /// Frames a speaker asks for at most in one pull, as Audio Toolbox renders by default.
  static let mostFrames = 4_096

  /// The channels, interleaved.
  let channels: Int
  private let pull: SoundOutput.Pull
  private let held: Mutex<[Float]>

  /// A feed of this many channels from the playout's pulls.
  ///
  /// - Parameters:
  ///   - channels: The channels, 1 or more.
  ///   - pull: Fills the frames asked for, interleaved.
  init(channels: Int, pull: @escaping SoundOutput.Pull) {
    let channels = max(channels, 1)
    self.channels = channels
    self.pull = pull
    held = Mutex([Float](repeating: 0, count: Self.mostFrames * channels))
  }

  /// The next frames the speaker plays, interleaved, handed to `write` a stretch at a time while they are held.
  ///
  /// - Parameters:
  ///   - frames: How many it asks for.
  ///   - write: Takes each stretch: its samples, which may hold more after it, the frame it starts at, and how many.
  func render(_ frames: Int, _ write: (_ samples: [Float], _ from: Int, _ count: Int) -> Void) {
    let pull = pull
    held.withLock { held in
      var written = 0
      while written < frames {
        let count = min(frames - written, Self.mostFrames)
        pull(&held, count)
        write(held, written, count)
        written += count
      }
    }
  }
}
