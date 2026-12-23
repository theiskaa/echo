/// Macs: every paired Mac, each on one card.
public struct MacsPageState: Equatable, Sendable {
  /// The paired Macs.
  public var macs: [MacCardState]
  /// What it says while no Mac is paired.
  public var empty: String
  /// What the cards' switches give a Mac, under them; nil where no card has one.
  public var footnote: String?

  /// Creates the page.
  public init(macs: [MacCardState], empty: String, footnote: String?) {
    self.macs = macs
    self.empty = empty
    self.footnote = footnote
  }
}
