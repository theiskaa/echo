/// The card of the Mac opened last, first on the home on iOS while no visit is open: what the home says of the Mac, as
/// its row would, and one large button, Watch, that opens it, with a small one at its side that opens it and takes
/// control, or, where every Mac opens controlled, Control alone; where it didn't answer, what to check on it and Try
/// Again. It shows no picture: a still of a Mac's screen shows only while a visit to it is open.
public struct LastMacState: Equatable, Sendable, Identifiable {
  /// "Last opened", over the card; nil for a Mac never opened here.
  public var heading: String?
  /// Its row's id, which its events send.
  public var id: String
  /// Its icon, its name and where it stands, as its row would say them.
  public var summary: HomeMacSummary
  /// "Watch", "Control" where Macs open controlled, or "Try Again" where the card says what to check.
  public var button: String
  /// What VoiceOver calls the button: "Watch Studio", as the name isn't on it.
  public var buttonSpoken: String
  /// The SF Symbol before the button's words.
  public var buttonSymbol: String
  /// What the button does: opens the Mac, or shows the visit being opened.
  public var action: HomeRowAction
  /// "Take Control", what VoiceOver calls the button that does so beside Watch; nil where it isn't offered.
  public var control: String?
  /// What to check or to do on the Mac; nil while nothing went wrong.
  public var trouble: HomeTroubleState?
  /// "More", what VoiceOver calls the button that opens the card's menu.
  public var more: String
  /// Whether its button is the one thing to do, drawn blue: not beside a visit that has something to answer or a
  /// Mac's page, nor while turning Local Network on is.
  public var isPrimary = true
  /// Whether it only says where its Mac stands, with neither button: beside the page that has all there is to do
  /// (``HomeState/beside(_:adding:)``).
  public var isQuiet = false

  /// Creates the card.
  public init(
    heading: String?,
    id: String,
    summary: HomeMacSummary,
    button: String,
    buttonSpoken: String,
    buttonSymbol: String,
    action: HomeRowAction,
    control: String? = nil,
    trouble: HomeTroubleState?,
    more: String
  ) {
    self.heading = heading
    self.id = id
    self.summary = summary
    self.button = button
    self.buttonSpoken = buttonSpoken
    self.buttonSymbol = buttonSymbol
    self.action = action
    self.control = control
    self.trouble = trouble
    self.more = more
  }
}
