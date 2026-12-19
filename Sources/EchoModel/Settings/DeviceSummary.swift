/// The device the person is at, on its card at the top of Settings: its icon, its name, a line on where it stands,
/// and, where the card changes its name, the button that does.
public struct DeviceSummary: Equatable, Sendable {
  /// Its name, as the person chose it or its own.
  public var name: String
  /// The SF Symbol for its icon.
  public var symbol: String
  /// The line under its name: "Sharing" or "Not shared" on a Mac, "This iPhone" on an iPhone.
  public var status: String
  /// Whether it is live, which lights the dot before the line: shared, on a Mac. Nil where the line has no dot.
  public var isLive: Bool?
  /// "Edit…", which opens the editor of its name; nil where the card has no button, as in the Mac's sidebar, whose
  /// Sharing page has it.
  public var edit: String?

  /// Creates the summary.
  public init(name: String, symbol: String, status: String, isLive: Bool?, edit: String? = nil) {
    self.name = name
    self.symbol = symbol
    self.status = status
    self.isLive = isLive
    self.edit = edit
  }
}
