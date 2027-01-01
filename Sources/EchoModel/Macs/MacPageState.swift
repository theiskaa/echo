/// A Mac's page in the card: the Mac drawn large with its state on its corner, its name, how it is reached, the button
/// that opens it or looks for it again, a note under it, its facts and Forget….
public struct MacPageState: Equatable, Sendable {
  /// Its id, which Open sends: the address it answers at now.
  public var id: String
  /// What stays the same as a look finds it at another address, so its page stays the same page.
  public var choiceID: String
  /// The SF Symbol for its kind.
  public var symbol: String
  /// Its state on its corner, if any: a tick while it can be opened.
  public var badge: ViewerBadge?
  /// Its name.
  public var name: String
  /// "Reached over Tailscale", "On this network", "Offline. Wake it, or check Tailscale on it.".
  public var line: String
  /// The dot before the line, where the line says the Mac's state as its row does; nil for none.
  public var dot: PanelMac.Dot?
  /// "Open", "Pair", "Try Again", "Switch" or "Check…"; on iOS "Watch" or "Control" for "Open".
  public var open: String
  /// Whether Open can be pressed.
  public var canOpen: Bool
  /// What stands in Open's place while the Mac can't be opened; nil while Open does.
  public var look: LookAgainState?
  /// Whether the Mac is drawn faded, as one offline or out of reach is; its words never are.
  public var isDimmed: Bool
  /// "Last opened today at 20:47", what opening it does, or what to check on one out of reach.
  public var note: String?
  /// "Edit Name and Icon…", the pencil beside its name; nil draws none.
  public var edit: String?
  /// Its name and icon while they are being changed from its page, if they are.
  public var editor: MacEditorState?
  /// When it was last opened and where it is reached, for a Mac opened from this device; nil for none.
  public var facts: MacPageFactsState?
  /// Forget…, last on the page, for a Mac opened from this device; nil for none.
  public var forget: MacForgetState?

  /// Creates the page, its `choiceID` its id unless given.
  public init(
    id: String,
    choiceID: String? = nil,
    symbol: String,
    badge: ViewerBadge?,
    name: String,
    line: String,
    dot: PanelMac.Dot? = nil,
    open: String,
    canOpen: Bool,
    look: LookAgainState? = nil,
    isDimmed: Bool,
    note: String?,
    edit: String?,
    editor: MacEditorState? = nil,
    facts: MacPageFactsState? = nil,
    forget: MacForgetState? = nil
  ) {
    self.id = id
    self.choiceID = choiceID ?? id
    self.symbol = symbol
    self.badge = badge
    self.name = name
    self.line = line
    self.dot = dot
    self.open = open
    self.canOpen = canOpen
    self.look = look
    self.isDimmed = isDimmed
    self.note = note
    self.edit = edit
    self.editor = editor
    self.facts = facts
    self.forget = forget
  }
}
