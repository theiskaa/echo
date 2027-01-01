/// This Mac at the sidebar's top: its name and kind, whether it is shared, with the switch, and under it who is using
/// it, what it needs and any problem.
public struct ThisMacState: Equatable, Sendable {
  /// "This Mac".
  public var heading: String
  /// Its name.
  public var name: String
  /// The SF Symbol for its kind.
  public var symbol: String
  /// "Sharing is on" or "Sharing is off".
  public var line: String
  /// Whether this Mac is shared.
  public var isSharing: Bool
  /// Whether the person may switch sharing now: not while an update hands it over.
  public var canShare: Bool
  /// What VoiceOver calls the switch: "Share this Mac".
  public var shareLabel: String
  /// The Mac using this one, if any.
  public var person: PanelPerson?
  /// What it needs while it is shared, such as "Screen Recording is off", and a problem, each with a way forward.
  public var callouts: [PanelCallout]
  /// A problem with no button, said in one line, if any.
  public var problemLine: String?

  /// Creates the row.
  public init(
    heading: String,
    name: String,
    symbol: String,
    line: String,
    isSharing: Bool,
    canShare: Bool = true,
    shareLabel: String,
    person: PanelPerson?,
    callouts: [PanelCallout],
    problemLine: String?
  ) {
    self.heading = heading
    self.name = name
    self.symbol = symbol
    self.line = line
    self.isSharing = isSharing
    self.canShare = canShare
    self.shareLabel = shareLabel
    self.person = person
    self.callouts = callouts
    self.problemLine = problemLine
  }
}
