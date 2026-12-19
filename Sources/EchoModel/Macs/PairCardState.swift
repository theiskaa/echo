/// This Mac's card on the pair page: an iPhone and an iPad above the title, a line saying what the code is for, and the
/// button that brings the code up.
public struct PairCardState: Equatable, Sendable {
  /// "Pair iPhone or iPad".
  public var title: String
  /// What the code is for, or what must be on first.
  public var line: String
  /// The button under the card; nil while none can help, as while an update takes sharing over.
  public var action: PairCardAction?

  /// Creates the card.
  public init(title: String, line: String, action: PairCardAction?) {
    self.title = title
    self.line = line
    self.action = action
  }
}
