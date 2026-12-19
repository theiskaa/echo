/// The readings one follow of the device tells. None until the network's first path has come: before it the network
/// reads as unmetered with no Low Data Mode, and each visit that resumed would say so for a moment. Then the reading as
/// it stands, and after it each one that differs from the last told.
package struct SignalReadings {
  /// What the device says now, told or not yet.
  package var facts = SavingFacts()
  private var told: SavingFacts?
  private var pathCame = false

  /// Creates the readings of a follow that has told nothing yet.
  package init() {}

  /// The device's network path came, or changed.
  ///
  /// - Parameters:
  ///   - satisfied: Whether the path carries traffic.
  ///   - metered: Whether it is metered.
  ///   - lowDataMode: Whether Low Data Mode is on for it.
  package mutating func path(satisfied: Bool, metered: Bool, lowDataMode: Bool) {
    facts.path(satisfied: satisfied, metered: metered, lowDataMode: lowDataMode)
    pathCame = true
  }

  /// The reading to tell now, which then counts as told; nil before the first path, and while nothing differs from the
  /// last one told.
  package mutating func next() -> SavingFacts? {
    guard pathCame, facts != told else {
      return nil
    }
    told = facts
    return facts
  }
}
