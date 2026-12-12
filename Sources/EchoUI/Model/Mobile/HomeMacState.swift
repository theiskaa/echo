/// A Mac's row on the home on iOS: its icon, its name, where it stands in one line, and what a tap on it does.
public struct HomeMacState: Equatable, Sendable, Identifiable {
  /// Its identity in the list, which its events send.
  public var id: String
  /// Its name.
  public var name: String
  /// The symbol for its kind of Mac.
  public var symbol: String
  /// "Sharing", "Can't reach", "Connecting…": the line's first half, which stands alone where the whole doesn't fit.
  public var status: String
  /// "Sharing · Tailscale", "Can't reach · opened Tuesday", "Connecting…".
  public var line: String
  /// The dot before the line, if any.
  public var dot: PanelMac.Dot?
  /// Whether it is drawn faded, as a Mac that didn't answer is.
  public var isDimmed: Bool
  /// What a tap on it does while the window is one column wide.
  public var action: HomeRowAction
  /// What VoiceOver says of it: "Studio. Sharing, over Tailscale."
  public var spoken: String
  /// What VoiceOver says its tap does while the window is one column wide: "Opens Studio."
  public var hint: String

  /// Creates the row.
  public init(
    id: String,
    name: String,
    symbol: String,
    status: String,
    line: String,
    dot: PanelMac.Dot?,
    isDimmed: Bool,
    action: HomeRowAction,
    spoken: String,
    hint: String
  ) {
    self.id = id
    self.name = name
    self.symbol = symbol
    self.status = status
    self.line = line
    self.dot = dot
    self.isDimmed = isDimmed
    self.action = action
    self.spoken = spoken
    self.hint = hint
  }
}
