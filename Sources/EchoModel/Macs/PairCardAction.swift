/// The button under the pair page's card.
public struct PairCardAction: Equatable, Sendable {
  /// What the button does.
  public enum Kind: Equatable, Sendable {
    /// Brings up the code to scan.
    case showCode
    /// Turns sharing on, which a code needs.
    case turnOn
  }

  /// What the button says: "Show Code", or "Turn On" while this Mac isn't shared.
  public var title: String
  /// What it does.
  public var kind: Kind

  /// Creates the action.
  public init(title: String, kind: Kind) {
    self.title = title
    self.kind = kind
  }
}
