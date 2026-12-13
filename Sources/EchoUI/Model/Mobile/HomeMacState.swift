/// A Mac's row on the home on iOS: its icon, its name, where it stands in one line, what a tap on it does, and what
/// VoiceOver calls its info button.
public struct HomeMacState: Equatable, Sendable, Identifiable {
  /// Its identity in the list, which its events send.
  public var id: String
  /// Its name.
  public var name: String
  /// The symbol for its kind of Mac.
  public var symbol: String
  /// "Ready", "Can't reach", "Connecting…": the line's first half, which stands alone where the whole doesn't fit.
  public var status: String
  /// "Ready · opened 2 h ago", "Can't reach · opened Tuesday", "Connecting…".
  public var line: String
  /// The dot before the line, if any.
  public var dot: PanelMac.Dot?
  /// Whether it is drawn faded, as an away Mac is.
  public var isDimmed: Bool
  /// What a tap on it does, at any width, and what its end shows.
  public var action: HomeRowAction
  /// What VoiceOver says of it: "Studio. Ready, opened 2 h ago."
  public var spoken: String
  /// What VoiceOver says its tap does: "Opens Studio."
  public var hint: String
  /// What VoiceOver calls its info button: "Details of Studio".
  public var info: String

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
    hint: String,
    info: String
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
    self.info = info
  }
}
