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
  /// Whether this Mac's screen reads as unlocked.
  let unlocked = Mutex(true)
  /// Waited for as a capture starts, when set.
  let starting = Mutex<(@Sendable () async -> Void)?>(nil)
  /// Waited for as a capture stops, when set.
  let stopping = Mutex<(@Sendable () async -> Void)?>(nil)
  private let carrying = Mutex<(@Sendable ([SoundChunk]) -> Void)?>(nil)
  private let failing = Mutex<(@Sendable () -> Void)?>(nil)

  /// The seam, for a session.
  var sounding: Sounding {
    Sounding(
      prepare: { _, carry, failed in
        self.counts.withLock { $0.prepared += 1 }
        self.carrying.withLock { $0 = carry }
        self.failing.withLock { $0 = failed }
        return Listening(
          cookie: Self.cookie,
          start: { stands in
            self.counts.withLock { $0.started += 1 }
            if let starting = self.starting.withLock({ $0 }) {
              await starting()
            }
            return self.starts.withLock { $0 } && stands()
          },
          stop: {
            self.counts.withLock { $0.stopped += 1 }
            if let stopping = self.stopping.withLock({ $0 }) {
              await stopping()
            }
          }
        )
      },
      unlockedHere: { self.unlocked.withLock { $0 } }
    )
  }

  /// Stops the capture by itself, as macOS would.
  func fail() {
    let failed = failing.withLock { $0 }
    failed?()
  }

  /// Plays chunks, as one callback of the capture would on its queue.
  ///
  /// - Parameter chunks: The chunks.
  func play(_ chunks: SoundChunk...) {
    let carry = carrying.withLock { $0 }
    carry?(chunks)
  }
}
