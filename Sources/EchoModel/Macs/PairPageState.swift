/// The card's page for the sidebar's "Pair…", and for no Mac listed yet: what to do on another Mac so it shows up here,
/// the Macs found nearby that this one can pair with, and what else this Mac offers. With no key to look with, it only
/// says why.
public struct PairPageState: Equatable, Sendable {
  /// "Pair a device to open", or "Pair a Device" once one is the person's, or while Echo can't tell.
  public var title: String
  /// What to do on the other Mac, or why Echo can't look for one.
  public var line: String
  /// Look Again; nil while no look can help.
  public var look: LookAgainState?
  /// The Macs nearby; nil while there are none.
  public var nearby: NearbyMacsState?
  /// Sharing this Mac, and a code for an iPhone or iPad; nil without this Mac's key, which both need.
  public var also: PairAlsoState?
  /// Whether the person asked for the page, by ⌘N or its row, so VoiceOver goes to its title: not as the arrows go
  /// through its row, which leaves VoiceOver in the list, nor while it shows for want of any Mac.
  public var isAsked: Bool

  /// Creates the page.
  public init(
    title: String,
    line: String,
    look: LookAgainState? = nil,
    nearby: NearbyMacsState? = nil,
    also: PairAlsoState? = nil,
    isAsked: Bool = false
  ) {
    self.title = title
    self.line = line
    self.look = look
    self.nearby = nearby
    self.also = also
    self.isAsked = isAsked
  }
}
