/// The side pace through one transfer, a second at a time, for its log lines: the rate it allowed, what went on the
/// wire, the queue it read against its target over its base, and its cuts, so a slow transfer shows what held it.
struct PaceTrace {
  private static let second: UInt64 = 1_000_000_000
  // The system log keeps about 1,024 bytes of a message: one of 120 seconds was cut at the 44th or 45th.
  static let perLine = 30

  private var last: UInt64?
  private var wire: UInt64 = 0
  private var cuts: Int
  private var seconds: [Second] = []

  // One second as noted, written out only for the lines, so noting does no more than copy numbers.
  private struct Second {
    let rate: Int
    let went: UInt64
    let queue: UInt64?
    let target: UInt64
    let base: UInt64?
    let cuts: Int

    var text: String {
      let queue = queue.map { "\($0 / 1_000_000)" } ?? "-"
      let base = base.map { "\($0 / 1_000_000)" } ?? "-"
      return "\(rate / 1000)/\(went) q\(queue)/\(target / 1_000_000)+\(base) c\(cuts)"
    }
  }

  /// Starts a trace as a transfer starts.
  ///
  /// - Parameter cuts: The pace's cuts so far.
  init(cuts: Int) {
    self.cuts = cuts
  }

  /// A probe came back: a second's entry once a second has passed since the last.
  ///
  /// - Parameters:
  ///   - pace: The pace as the probe left it.
  ///   - wire: The bytes on the wire so far.
  ///   - at: When, in host time.
  mutating func note(_ pace: SidePace, wire: UInt64, at: UInt64) {
    guard let last else {
      self.last = at
      self.wire = wire
      return
    }
    guard at >= last + Self.second else {
      return
    }
    let went = (wire - min(self.wire, wire)) * Self.second / (at - last) / 1000
    seconds.append(
      Second(
        rate: pace.bytesPerSecond,
        went: went,
        queue: pace.queue,
        target: pace.target,
        base: pace.base,
        cuts: pace.cuts - cuts
      )
    )
    self.last = at
    self.wire = wire
    cuts = pace.cuts
  }

  /// Each second as rate/sent KB/s, queue/target+base ms and cuts, in lines of ``perLine``, each after the second it
  /// starts at, counted from 0.
  var lines: [String] {
    stride(from: 0, to: seconds.count, by: Self.perLine)
      .map { start in
        let group = seconds[start..<min(start + Self.perLine, seconds.count)]
          .map(\.text)
          .joined(separator: " ")
        return "\(start): \(group)"
      }
  }
}
