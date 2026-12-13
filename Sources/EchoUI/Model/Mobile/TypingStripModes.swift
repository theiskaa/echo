/// The strip's choice of how typing goes while the keyboard is up: Live, each key to the Mac as it is typed, or Line,
/// a line written here with corrections and inserted when the person says.
public struct TypingStripModes: Equatable, Sendable {
  /// What VoiceOver calls the choice, "Typing".
  public var label: String
  /// "Live".
  public var live: String
  /// "Line".
  public var line: String
  /// Whether Line is on.
  public var lineOn: Bool
  /// Whether the choice can change now: nothing waits in the line.
  public var canSwitch: Bool

  /// Creates the choice.
  public init(label: String, live: String, line: String, lineOn: Bool, canSwitch: Bool) {
    self.label = label
    self.live = live
    self.line = line
    self.lineOn = lineOn
    self.canSwitch = canSwitch
  }
}
