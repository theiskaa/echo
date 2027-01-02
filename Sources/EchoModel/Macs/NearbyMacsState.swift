/// The Macs found nearby that this one isn't paired with, on the pair page, each with Pair.
public struct NearbyMacsState: Equatable, Sendable {
  /// "Nearby".
  public var heading: String
  /// "Pair", on each row.
  public var pair: String
  /// The Macs, in the order the sidebar lists them.
  public var macs: [NearbyMacState]

  /// The Mac whose Pair is the page's one thing to do, drawn blue, by its row's id: the first that can be paired with
  /// now; nil while none can.
  public var main: String? {
    macs.first(where: \.canPair)?.id
  }

  /// Creates the list.
  public init(heading: String, pair: String, macs: [NearbyMacState]) {
    self.heading = heading
    self.pair = pair
    self.macs = macs
  }
}
