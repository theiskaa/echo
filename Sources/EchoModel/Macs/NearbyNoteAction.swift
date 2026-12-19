/// The link at the end of the pair page's line while no Mac is nearby.
public struct NearbyNoteAction: Equatable, Sendable {
  /// What the link does.
  public enum Kind: Equatable, Sendable {
    /// Looks for the Macs again.
    case lookAgain
  }

  /// What the link says: "Look Again".
  public var title: String
  /// What it does.
  public var kind: Kind

  /// Creates the action.
  public init(title: String, kind: Kind) {
    self.title = title
    self.kind = kind
  }
}
