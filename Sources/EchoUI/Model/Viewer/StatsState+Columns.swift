extension StatsState {
  /// The lines in a run for each column, in their order, each as long as any other or one longer, the longer first.
  ///
  /// - Parameter count: How many columns; fewer than one is one.
  /// - Returns: The runs; fewer than `count` where there are fewer lines than columns, and none for no lines.
  func columns(_ count: Int) -> [[StatsLine]] {
    let count = min(max(1, count), lines.count)
    var runs: [[StatsLine]] = []
    var rest = lines[...]
    for column in 0..<count {
      // What is left, shared by the columns left: the longer runs come first.
      let left = count - column
      let length = (rest.count + left - 1) / left
      runs.append(Array(rest.prefix(length)))
      rest = rest.dropFirst(length)
    }
    return runs
  }
}
