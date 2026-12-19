/// What this device says of its network, for the profile sound is asked in: a metered network is sent mono, and Low
/// Data Mode, while the person lets Echo save energy, the least.
public struct SoundNetwork: Sendable, Equatable {
  /// Whether the network is metered, as cellular or a personal hotspot.
  public var metered: Bool
  /// Whether Low Data Mode is on for it and the person lets Echo save for it.
  public var lowData: Bool

  /// Creates the network's facts.
  ///
  /// - Parameters:
  ///   - metered: Whether it is metered.
  ///   - lowData: Whether Low Data Mode is on and Echo saves for it.
  public init(metered: Bool = false, lowData: Bool = false) {
    self.metered = metered
    self.lowData = lowData
  }
}
