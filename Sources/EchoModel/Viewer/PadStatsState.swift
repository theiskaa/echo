/// The stats as the pad under an iOS picture shows them: the numbers a person glances at, large, and under them the
/// rest on one grid.
public struct PadStatsState: Equatable, Sendable {
  /// A number large enough to read at a glance: its value, its unit and what it measures.
  public struct Glance: Equatable, Sendable, Identifiable {
    /// What is measured; also tells it apart: "Delay".
    public var label: String
    /// The number alone: "18".
    public var value: String
    /// Its unit: "ms"; empty while nothing is measured yet.
    public var unit: String

    /// Its identity: its label.
    public var id: String {
      label
    }

    /// Creates the number.
    ///
    /// - Parameters:
    ///   - label: What is measured.
    ///   - value: The number alone.
    ///   - unit: Its unit.
    public init(label: String, value: String, unit: String) {
      self.label = label
      self.value = value
      self.unit = unit
    }
  }

  /// The numbers to glance at, in order.
  public var glances: [Glance]
  /// How the picture comes out: the grid's leading column.
  public var picture: [StatsLine]
  /// Where its time goes: the grid's trailing column.
  public var time: [StatsLine]
  /// Lines too long for a column, each across the card; often none.
  public var wide: [StatsLine]

  /// Creates the stats.
  ///
  /// - Parameters:
  ///   - glances: The numbers to glance at.
  ///   - picture: The leading column.
  ///   - time: The trailing column.
  ///   - wide: Lines across the card.
  public init(glances: [Glance], picture: [StatsLine], time: [StatsLine], wide: [StatsLine]) {
    self.glances = glances
    self.picture = picture
    self.time = time
    self.wide = wide
  }
}
