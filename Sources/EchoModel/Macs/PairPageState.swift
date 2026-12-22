/// The card's page for the plus in the sidebar, and for no Mac listed yet: what to do on another Mac so it shows up
/// here, the Macs found nearby that this one can pair with, and what else this Mac offers. With no key to look with, it
/// only says why.
public struct PairPageState: Equatable, Sendable {
  /// "Add your first Mac", or "Add a Mac" once one is the person's, or while Echo can't tell.
  public var title: String
  /// What to do on the other Mac, or why Echo can't look for one.
  public var line: String
  /// Look Again; nil while no look can help.
  public var look: LookAgainState?
  /// The Macs nearby; nil while there are none.
  public var nearby: NearbyMacsState?
  /// Sharing this Mac, and a code for an iPhone or iPad; nil without this Mac's key, which both need.
  public var also: PairAlsoState?

  /// Creates the page.
  public init(
    title: String,
    line: String,
    look: LookAgainState? = nil,
    nearby: NearbyMacsState? = nil,
    also: PairAlsoState? = nil
  ) {
    self.title = title
    self.line = line
    self.look = look
    self.nearby = nearby
    self.also = also
  }
}
