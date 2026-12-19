import Foundation

/// How a run of values spread, kept as counts in fixed buckets, so the counts of many log lines add up to the spread of
/// a whole run, where their medians wouldn't. A time goes in a bucket a quarter of a doubling wide, from under a
/// millisecond to about 46 s, so a median read from them is within a fifth of the true one; a small whole number, such
/// as a quantizer or how many frames wait, goes in a bucket of its own. Adding allocates nothing.
///
/// Its line is "count/largest/bucket:count,…", the largest in whole milliseconds for times, with the buckets that
/// counted anything: bucket 0 holds times under a millisecond, and bucket b above it times under 2^(b/4) ms.
public struct Spread: Sendable {
  /// What the values are.
  public enum Kind: Sendable {
    /// Durations in nanoseconds.
    case time
    /// Whole numbers, each up to the last bucket its own.
    case whole
  }

  static let buckets = 64
  private static let millisecond: UInt64 = 1_000_000

  private let kind: Kind
  private var counts = [UInt32](repeating: 0, count: buckets)
  private var largest: UInt64 = 0

  /// How many values were added.
  public private(set) var count = 0

  /// Nothing yet.
  ///
  /// - Parameter kind: What the values are.
  public init(_ kind: Kind) {
    self.kind = kind
  }

  /// Adds a value.
  ///
  /// - Parameter value: A duration in nanoseconds, or a whole number.
  public mutating func add(_ value: UInt64) {
    let bucket =
      switch kind {
      case .time: Self.bucket(ofTime: value)
      case .whole: Int(min(value, UInt64(Self.buckets - 1)))
      }
    counts[bucket] &+= 1
    count += 1
    largest = max(largest, value)
  }

  /// The bucket a duration goes in.
  ///
  /// - Parameter ns: The duration in nanoseconds.
  /// - Returns: 0 under a millisecond, else the bucket whose upper edge, 2^(b/4) ms, is the first above it.
  public static func bucket(ofTime ns: UInt64) -> Int {
    guard ns >= millisecond else {
      return 0
    }
    let quarters = 4 * log2(Double(ns) / Double(millisecond))
    return min(buckets - 1, 1 + Int(quarters.rounded(.down)))
  }

  /// The spread as the log shows it; "0" when nothing was added.
  public var line: String {
    guard count > 0 else {
      return "0"
    }
    let shown = kind == .time ? largest / Self.millisecond : largest
    let filled = counts.indices.filter { counts[$0] > 0 }
      .map { "\($0):\(counts[$0])" }
      .joined(separator: ",")
    return "\(count)/\(shown)/\(filled)"
  }

  /// Starts over, keeping its buckets.
  public mutating func clear() {
    for index in counts.indices {
      counts[index] = 0
    }
    count = 0
    largest = 0
  }
}
