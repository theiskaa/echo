/// The card of the Mac opened last, first on the home on iOS while no visit is open: its icon, its name, where it
/// stands in one line, and one large button, Watch, that opens it; where it didn't answer, what to check on it and Try
/// Again. It shows no picture: a still of a Mac's screen shows only while a visit to it is open.
public struct LastMacState: Equatable, Sendable, Identifiable {
  /// "Last opened", over the card; nil for a Mac never opened here.
  public var heading: String?
  /// Its row's id, which its events send.
  public var id: String
  /// Its name.
  public var name: String
  /// The symbol for its kind of Mac.
  public var symbol: String
  /// "Ready", "Didn't answer just now": the line's first half, which stands alone where the whole doesn't fit.
  public var status: String
  /// "Ready · opened 2 h ago".
  public var line: String
  /// The dot before the line, if any.
  public var dot: PanelMac.Dot?
  /// Whether its icon is drawn faded, as an away Mac's is.
  public var isDimmed: Bool
  /// "Watch Studio", or "Try Again" where the card says what to check.
  public var button: String
  /// The SF Symbol before the button's words.
  public var buttonSymbol: String
  /// What the button does: opens the Mac, or shows the visit being opened.
  public var action: HomeRowAction
  /// Why the Mac may not have answered and what to check; nil while nothing went wrong.
  public var trouble: HomeTroubleState?
  /// "More", what VoiceOver calls the button that opens the card's menu.
  public var more: String
  /// What VoiceOver says of it: "Studio. Ready, opened 2 h ago."
  public var spoken: String

  /// Creates the card.
  public init(
    heading: String?,
    id: String,
    name: String,
    symbol: String,
    status: String,
    line: String,
    dot: PanelMac.Dot?,
    isDimmed: Bool,
    button: String,
    buttonSymbol: String,
    action: HomeRowAction,
    trouble: HomeTroubleState?,
    more: String,
    spoken: String
  ) {
    self.heading = heading
    self.id = id
    self.name = name
    self.symbol = symbol
    self.status = status
    self.line = line
    self.dot = dot
    self.isDimmed = isDimmed
    self.button = button
    self.buttonSymbol = buttonSymbol
    self.action = action
    self.trouble = trouble
    self.more = more
    self.spoken = spoken
  }
}
