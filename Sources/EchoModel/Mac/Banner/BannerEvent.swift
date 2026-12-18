/// What the person at the shared Mac does with the banner.
public enum BannerEvent: Equatable, Sendable {
  /// Ends the session.
  case stop
  /// Takes the step that gives the Mac connected what this one can't yet, as the permission's row would.
  case fix(SettingsEvent)
  /// Answers whether the Mac connected may hear this one, to the question with this id.
  case hear(Bool, ask: Int)
}
