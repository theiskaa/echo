/// The Macs found nearby that this one isn't paired with, on the pair page, each with Pair.
public struct NearbyMacsState: Equatable, Sendable {
  /// "Nearby Devices".
  public var heading: String
  /// "Pair", on each row.
  public var pair: String
  /// The Macs, in the order the sidebar lists them.
  public var macs: [NearbyMacState]

  /// Creates the list.
  public init(heading: String, pair: String, macs: [NearbyMacState]) {
    self.heading = heading
    self.pair = pair
    self.macs = macs
  }
}
