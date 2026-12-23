/// A Mac's row on the home on iOS: what the home says of it, what a tap on it does, and what VoiceOver calls its info
/// button.
public struct HomeMacState: Equatable, Sendable, Identifiable {
  /// Its id, which its events send: the address it answers at now.
  public var id: String
  /// What stays the same as a look finds it at another address, so its row stays the same row.
  public var choiceID: String
  /// Its icon, its name and where it stands, as the card of the Mac opened last would say them.
  public var summary: HomeMacSummary
  /// What a tap on it does, at any width, and what its end shows.
  public var action: HomeRowAction
  /// What VoiceOver says its tap does: "Opens Studio."
  public var hint: String
  /// What VoiceOver calls its info button: "Details of Studio".
  public var info: String
  /// Whether pairing it is what there is to do on the home, its word then drawn as the blue button: a Mac found
  /// nearby while this device knows none, but beside its own page, whose button pairs it.
  public var isPrimary: Bool

  /// Creates the row, its `choiceID` its id unless given.
  public init(
    id: String,
    choiceID: String? = nil,
    summary: HomeMacSummary,
    action: HomeRowAction,
    hint: String,
    info: String,
    isPrimary: Bool = false
  ) {
    self.id = id
    self.choiceID = choiceID ?? id
    self.summary = summary
    self.action = action
    self.hint = hint
    self.info = info
    self.isPrimary = isPrimary
  }
}
