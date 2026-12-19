/// The Macs found nearby that this one isn't paired with, each with Pair; or, with none, why, and what to do.
public struct NearbyMacsState: Equatable, Sendable {
  /// "Nearby Macs".
  public var heading: String
  /// "Pair", on each row.
  public var pair: String
  /// The Macs, in the order the sidebar lists them.
  public var macs: [NearbyMacState]
  /// What stands in their place while there are none: a look under way, none found, or no key to look with.
  public var note: NearbyNoteState?

  /// Creates the list.
  public init(heading: String, pair: String, macs: [NearbyMacState], note: NearbyNoteState?) {
    self.heading = heading
    self.pair = pair
    self.macs = macs
    self.note = note
  }
}
