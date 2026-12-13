/// A tip over the keys row: the first time its Paste is used, how to paste without iOS asking each time, with the
/// button that opens Echo's page in the system's Settings, where that is set; why a Paste sent nothing, with the button
/// that pastes the Mac's own copy instead; or, where Reduce Motion stops the middle's slide, that its keys scroll.
public struct KeyRowTip: Equatable, Sendable {
  /// "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo."
  public var words: String
  /// "Open Settings"; nil for a tip with no button.
  public var open: String?
  /// What its button does.
  public var action: KeyRowEvent

  /// Creates the tip.
  public init(words: String, open: String?, action: KeyRowEvent = .openSystemSettings) {
    self.words = words
    self.open = open
    self.action = action
  }
}
