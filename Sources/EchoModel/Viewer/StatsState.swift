/// What the stats overlay over the picture shows.
public struct StatsState: Equatable, Sendable {
  /// The lines, in order.
  public var lines: [StatsLine]

  /// Creates the state.
  public init(lines: [StatsLine]) {
    self.lines = lines
  }
}
