import Foundation
import Synchronization

/// Carries one setup's chunks from the capture queue to the session's sender, numbered, never waiting: the sender keeps
/// the newest one waiting while one is sent. Closed, it drops whatever the capture still hands it.
final class SoundLine: Sendable {
  private let numbering: Mutex<SoundNumbering?>
  private let send: @Sendable (Data) -> Void

  /// A line for a setup.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - send: Hands a datagram to the sender, without waiting.
  init(epoch: UInt32, send: @escaping @Sendable (Data) -> Void) {
    numbering = Mutex(SoundNumbering(epoch: epoch))
    self.send = send
  }

  /// Sends a chunk, unless the line is closed.
  ///
  /// - Parameter chunk: The chunk.
  func carry(_ chunk: SoundChunk) {
    let datagram = numbering.withLock { numbering in
      numbering?.datagram(for: chunk)
    }
    if let datagram {
      send(datagram)
    }
  }

  /// Drops everything from now on.
  func close() {
    numbering.withLock { $0 = nil }
  }
}
