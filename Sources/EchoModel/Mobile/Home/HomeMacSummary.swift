/// What the home says of a Mac wherever it shows it, on its row or on the card of the Mac opened last: its icon, its
/// name, where it stands in one line with the dot before it, whether it is faded, and what VoiceOver says of it.
public struct HomeMacSummary: Equatable, Sendable {
  /// Its name.
  public var name: String
  /// The symbol for its kind of Mac.
  public var symbol: String
  /// "Ready", "Can't reach", "Didn't answer just now": the line's first half, which stands alone where the whole
  /// doesn't fit.
  public var status: String
  /// "Ready · opened 2 h ago", "Can't reach · opened Tuesday", "Connecting…".
  public var line: String
  /// The dot before the line, if any.
  public var dot: PanelMac.Dot?
  /// Whether it is drawn faded, as an away Mac is.
  public var isDimmed: Bool
  /// What VoiceOver says of it: "Studio. Ready, opened 2 h ago."
  public var spoken: String

  /// Creates the summary.
  public init(
    name: String,
    symbol: String,
    status: String,
    line: String,
    dot: PanelMac.Dot?,
    isDimmed: Bool,
    spoken: String
  ) {
    self.name = name
    self.symbol = symbol
    self.status = status
    self.line = line
    self.dot = dot
    self.isDimmed = isDimmed
    self.spoken = spoken
  }
}
