import Foundation
import Synchronization

@testable import EchoHost

/// Sound that counts what is made, started and stopped, and plays what the test hands it.
final class FakeSound: Sendable {
  /// The cookie each setup's encoder gives.
  static let cookie = Data([1, 2, 3])
  /// How many encoders were made, captures started and stopped.
  let counts = Mutex((prepared: 0, started: 0, stopped: 0))
  /// Whether a capture starts.
  let starts = Mutex(true)
  private let carrying = Mutex<(@Sendable (SoundChunk) -> Void)?>(nil)

  /// The seam, for a session.
  var sounding: Sounding {
    Sounding { _, carry in
      self.counts.withLock { $0.prepared += 1 }
      self.carrying.withLock { $0 = carry }
      return Listening(
        cookie: Self.cookie,
        start: {
          self.counts.withLock { $0.started += 1 }
          return self.starts.withLock { $0 }
        },
        stop: { self.counts.withLock { $0.stopped += 1 } }
      )
    }
  }

  /// Plays a chunk, as the capture would on its queue.
  ///
  /// - Parameter chunk: The chunk.
  func play(_ chunk: SoundChunk) {
    let carry = carrying.withLock { $0 }
    carry?(chunk)
  }
}
