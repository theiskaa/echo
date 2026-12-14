import Synchronization

/// Hands the speaker as many frames as it asks for at a time, from the playout's chunks of 10 ms: what one chunk has
/// left goes first, then whole new chunks, pulled as they are needed. The speaker's own thread calls it, and it only
/// copies: its buffers are made once, at the most a speaker asks for, and grow only for a speaker that asks for more.
final class SoundFeed: Sendable {
  /// Frames in each chunk the playout fills: 10 ms.
  static let chunkFrames = 480
  /// Frames a speaker asks for at most at a time, as Audio Toolbox renders by default.
  static let mostFrames = 4_096

  private struct Held {
    var chunk: [Float]
    // Frames of the chunk already handed on.
    var used: Int
    var out: [Float]
  }

  /// The channels, interleaved.
  let channels: Int
  private let pull: SoundOutput.Pull
  private let held: Mutex<Held>

  /// A feed of this many channels from the playout's pulls.
  ///
  /// - Parameters:
  ///   - channels: The channels, 1 or more.
  ///   - pull: Fills each chunk of 10 ms, interleaved.
  init(channels: Int, pull: @escaping SoundOutput.Pull) {
    let channels = max(channels, 1)
    self.channels = channels
    self.pull = pull
    let chunk = [Float](repeating: 0, count: Self.chunkFrames * channels)
    held = Mutex(
      Held(chunk: chunk, used: Self.chunkFrames, out: [Float](repeating: 0, count: Self.mostFrames * channels))
    )
  }

  /// The next frames the speaker plays, interleaved, handed to `write` while they are held.
  ///
  /// - Parameters:
  ///   - frames: How many it asks for.
  ///   - write: Takes them; the array may hold more after them, which aren't the speaker's.
  func render(_ frames: Int, _ write: ([Float]) -> Void) {
    let (channels, pull) = (channels, pull)
    held.withLock { held in
      if held.out.count < frames * channels {
        held.out = [Float](repeating: 0, count: frames * channels)
      }
      var written = 0
      while written < frames {
        if held.used == Self.chunkFrames {
          for index in held.chunk.indices {
            held.chunk[index] = 0
          }
          pull(&held.chunk)
          held.used = 0
        }
        let taken = min(frames - written, Self.chunkFrames - held.used)
        for index in 0..<(taken * channels) {
          held.out[written * channels + index] = held.chunk[held.used * channels + index]
        }
        held.used += taken
        written += taken
      }
      write(held.out)
    }
  }
}
