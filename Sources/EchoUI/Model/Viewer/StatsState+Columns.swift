extension StatsState {
  /// The lines in a run for each column, in their order, each as long as the next or one longer.
  ///
  /// - Parameter count: How many columns; fewer than one is one.
  /// - Returns: The runs; fewer than `count` where the lines don't fill them.
  func columns(_ count: Int) -> [[StatsLine]] {
    let count = max(1, count)
    let length = max(1, (lines.count + count - 1) / count)
    return stride(from: .zero, to: lines.count, by: length)
      .map { Array(lines[$0..<min($0 + length, lines.count)]) }
  }
}
