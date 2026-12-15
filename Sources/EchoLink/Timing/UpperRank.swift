/// The percentile rule of the overlay's numbers and a file transfer's log line: the value of a sorted sample with the
/// percentile's share of the sample below it, the share counted in whole values. Of 1...20 the 50th is 11 and the 95th
/// is 20. The bench and the link log's reader take the nearest rank instead, 10 and 19, so numbers compare only with
/// numbers taken by the same rule.
public enum UpperRank {
  /// The value at a percentile.
  ///
  /// - Parameters:
  ///   - sorted: The sample, smallest first.
  ///   - percent: The percentile, 0 to 100.
  /// - Returns: The value, or nil for an empty sample.
  public static func value<Value>(in sorted: [Value], percent: Int) -> Value? {
    guard !sorted.isEmpty else {
      return nil
    }
    return sorted[min(sorted.count - 1, sorted.count * percent / 100)]
  }
}
