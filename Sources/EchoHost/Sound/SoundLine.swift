import Foundation
import Synchronization

/// Carries one setup's chunks from the capture queue to the session's sender, numbered, never waiting: the sender keeps
/// the newest one waiting while one is sent. It carries nothing until it is opened, nor once it is closed.
final class SoundLine: Sendable {
  /// The setup's epoch.
  let epoch: UInt32
  private let numbering = Mutex<SoundNumbering?>(nil)
  private let send: @Sendable (UInt32, Data) -> Void

  /// A line for a setup, not yet open.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - send: Hands a datagram of the epoch to the sender, without waiting.
  init(epoch: UInt32, send: @escaping @Sendable (UInt32, Data) -> Void) {
    self.epoch = epoch
    self.send = send
  }

  /// Starts carrying, from the run's start.
  func open() {
    let epoch = epoch
    numbering.withLock { $0 = SoundNumbering(epoch: epoch) }
  }

  /// Sends a chunk, while the line is open: handed on under the line's lock, so none goes once it is closed.
  ///
  /// - Parameter chunk: The chunk.
  func carry(_ chunk: SoundChunk) {
    let (epoch, send) = (epoch, send)
    numbering.withLock { numbering in
      if let datagram = numbering?.datagram(for: chunk) {
        send(epoch, datagram)
      }
    }
  }

  /// Drops everything from now on.
  func close() {
    numbering.withLock { $0 = nil }
  }
}
