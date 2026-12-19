import Foundation

/// The datagrams one capture callback made, for the session's sender: they go together, in order, so one callback's
/// packets never push each other out of the sender's queue.
struct SoundBatch: Sendable {
  /// The setup's epoch.
  let epoch: UInt32
  /// The datagrams, in order.
  let datagrams: [Data]
  /// What counts the setup's sound.
  let tally: SoundTally
}
