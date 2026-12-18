/// A Mac's row on the home on iOS: what the home says of it, what a tap on it does, and what VoiceOver calls its info
/// button.
public struct HomeMacState: Equatable, Sendable, Identifiable {
  /// Its identity in the list, which its events send.
  public var id: String
  /// Its icon, its name and where it stands, as the card of the Mac opened last would say them.
  public var summary: HomeMacSummary
  /// What a tap on it does, at any width, and what its end shows.
  public var action: HomeRowAction
  /// What VoiceOver says its tap does: "Opens Studio."
  public var hint: String
  /// What VoiceOver calls its info button: "Details of Studio".
  public var info: String

  /// Creates the row.
  public init(
    id: String,
    summary: HomeMacSummary,
    action: HomeRowAction,
    hint: String,
    info: String
  ) {
    self.id = id
    self.summary = summary
    self.action = action
    self.hint = hint
    self.info = info
  }
}
