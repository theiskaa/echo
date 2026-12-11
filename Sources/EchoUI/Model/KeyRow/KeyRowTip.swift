/// A tip over the keys row, shown once: the first time its Paste is used, how to paste without iOS asking each time,
/// with the button that opens Echo's page in the system's Settings, where that is set; or, where Reduce Motion stops
/// the middle's slide, that its keys scroll.
public struct KeyRowTip: Equatable, Sendable {
  /// "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo."
  public var words: String
  /// "Open Settings"; nil for a tip with no button.
  public var open: String?

  /// Creates the tip.
  public init(words: String, open: String?) {
    self.words = words
    self.open = open
  }
}
