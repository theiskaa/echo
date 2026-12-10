/// What the device says of itself that Echo saves for, and whether the person lets it: the device's signals give the
/// rest, and the stage adds the person's Save Energy.
nonisolated struct SavingFacts: Equatable, Sendable {
  /// How warm the device is.
  var heat = Heat.cool
  /// Whether Low Power Mode is on.
  var lowPowerMode = false
  /// Whether the device is on power: charging, or full on its charger.
  var onPower = false
  /// Whether its network is metered, as cellular or a personal hotspot.
  var metered = false
  /// Whether Low Data Mode is on for its network.
  var lowDataMode = false
  /// Whether the person lets Echo save for Low Power Mode and Low Data Mode: on unless they turned it off.
  var saveEnergy = true

  /// The device's network path changed. Only a path that carries traffic says what the network is: one that doesn't,
  /// as while Wi-Fi rejoins, reads as unmetered with no Low Data Mode, so the last one that did stands.
  ///
  /// - Parameters:
  ///   - satisfied: Whether the path carries traffic.
  ///   - metered: Whether it is metered.
  ///   - lowDataMode: Whether Low Data Mode is on for it.
  mutating func path(satisfied: Bool, metered: Bool, lowDataMode: Bool) {
    guard satisfied else {
      return
    }
    self.metered = metered
    self.lowDataMode = lowDataMode
  }
}
