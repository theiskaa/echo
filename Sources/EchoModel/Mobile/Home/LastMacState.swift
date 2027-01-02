/// The card of the Mac opened last, first on the home on iOS while no visit is open: what the home says of the Mac, as
/// its row would, and the button that opens it as the person starts, Watch or Control, with the other way to open it
/// beside it; where it didn't answer, what to check on it and Try Again. It shows no picture: a still of a Mac's screen
/// shows only while a visit to it is open.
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
  /// What the button sends: to watch the Mac or to control it, as its words say, also while the Mac is being opened; or
  /// to try it again.
  public var event: MobileEvent
  /// Whether the Mac is being opened.
  public var isOpening: Bool
  /// The other way to open it, beside that button; nil where it isn't offered.
  public var other: OtherOpenState?
  /// What to check or to do on the Mac; nil while nothing went wrong.
  public var trouble: HomeTroubleState?
  /// "More", what VoiceOver calls the button that opens the card's menu.
  public var more: String
  /// Whether its button is the one thing to do, drawn blue: not beside a visit that has something to answer or a
  /// Mac's page, nor while turning Local Network on is.
  public var isPrimary = true
  /// Whether it only says where its Mac stands, with no button: beside the page that has all there is to do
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
    event: MobileEvent,
    isOpening: Bool = false,
    other: OtherOpenState? = nil,
    trouble: HomeTroubleState?,
    more: String
  ) {
    self.heading = heading
    self.id = id
    self.summary = summary
    self.button = button
    self.buttonSpoken = buttonSpoken
    self.buttonSymbol = buttonSymbol
    self.event = event
    self.isOpening = isOpening
    self.other = other
    self.trouble = trouble
    self.more = more
  }
}
