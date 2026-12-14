import Foundation
import Synchronization

/// Carries one setup's chunks from the capture queue to the session's sender, numbered, never waiting: each capture
/// callback's datagrams go as one batch. It carries nothing until it is opened, nor once it is closed.
final class SoundLine: Sendable {
  /// The setup's epoch.
  let epoch: UInt32
  /// What counts the setup's sound.
  let tally = SoundTally()
  private let numbering = Mutex<SoundNumbering?>(nil)
  private let send: @Sendable (SoundBatch) -> Void

  /// A line for a setup, not yet open.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - send: Hands a batch to the sender, without waiting.
  init(epoch: UInt32, send: @escaping @Sendable (SoundBatch) -> Void) {
    self.epoch = epoch
    self.send = send
  }

  /// Starts carrying, from the run's start.
  func open() {
    let epoch = epoch
    numbering.withLock { $0 = SoundNumbering(epoch: epoch) }
  }

  /// Sends one callback's chunks, while the line is open: handed on under the line's lock, so none goes once it is
  /// closed.
  ///
  /// - Parameter chunks: The chunks, in order.
  func carry(_ chunks: [SoundChunk]) {
    let (epoch, send, tally) = (epoch, send, tally)
    numbering.withLock { numbering in
      guard numbering != nil else {
        return
      }
      var datagrams: [Data] = []
      for chunk in chunks {
        if let datagram = numbering?.datagram(for: chunk) {
          datagrams.append(datagram)
        } else if case .lost = chunk {
          tally.lost()
        } else {
          tally.oversize()
        }
        if case .quiet = chunk {
          tally.quiet()
        }
      }
      if !datagrams.isEmpty {
        send(SoundBatch(epoch: epoch, datagrams: datagrams, tally: tally))
      }
    }
  }

  /// Drops everything from now on.
  func close() {
    numbering.withLock { $0 = nil }
  }
}
