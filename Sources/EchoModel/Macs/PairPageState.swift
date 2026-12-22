/// The card's page for the plus in the sidebar, and for no Mac listed yet: this Mac's own card for pairing an iPhone or
/// iPad, and under it the Macs found nearby that this one can pair with.
public struct PairPageState: Equatable, Sendable {
  /// What pairs an iPhone or iPad with this Mac.
  public var card: PairCardState
  /// The Macs nearby, or why there are none.
  public var nearby: NearbyMacsState

  /// Creates the page.
  public init(card: PairCardState, nearby: NearbyMacsState) {
    self.card = card
    self.nearby = nearby
  }
}
