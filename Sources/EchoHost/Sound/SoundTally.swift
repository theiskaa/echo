import Synchronization

/// What became of one setup's packets on this Mac, for the log as it stops: how many went and their bytes, and how
/// many were dropped where and why. Counts only, never sound.
final class SoundTally: Sendable {
  private struct Counts {
    var sent = 0
    var bytes = 0
    var quiet = 0
    var lost = 0
    var oversize = 0
    var replaced = 0
    var withheld = 0
    var failed = 0
  }

  private let counts = Mutex(Counts())

  /// One datagram handed over.
  ///
  /// - Parameter bytes: Its length.
  func sent(_ bytes: Int) {
    counts.withLock { counts in
      counts.sent += 1
      counts.bytes += bytes
    }
  }

  /// One quiet mark made.
  func quiet() {
    counts.withLock { $0.quiet += 1 }
  }

  /// One packet's time the encoder failed on.
  func lost() {
    counts.withLock { $0.lost += 1 }
  }

  /// One packet too long for a datagram, dropped.
  func oversize() {
    counts.withLock { $0.oversize += 1 }
  }

  /// Datagrams pushed out of the sender's queue by newer ones, as the sender fell behind.
  ///
  /// - Parameter count: How many.
  func replaced(_ count: Int) {
    counts.withLock { $0.replaced += count }
  }

  /// One datagram held back at the last moment, its setup stopped meanwhile.
  func withheld() {
    counts.withLock { $0.withheld += 1 }
  }

  /// One datagram the connection didn't take.
  func failed() {
    counts.withLock { $0.failed += 1 }
  }

  /// The counts as the log shows them.
  var logLine: String {
    let counts = counts.withLock { $0 }
    return "sent \(counts.sent) (\(counts.bytes) B), \(counts.quiet) quiet; dropped \(counts.lost) lost in encoding, "
      + "\(counts.oversize) too long, \(counts.replaced) behind, \(counts.withheld) stopped, \(counts.failed) failed"
  }
}
