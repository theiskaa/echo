/// Back and forward before the section's name, through the sections visited, as System Settings has them.
public struct SettingsHistoryState: Equatable, Sendable {
  /// "Back".
  public var back: String
  /// "Forward".
  public var forward: String
  /// Whether there is a section to go back to.
  public var canGoBack: Bool
  /// Whether there is a section to go forward to.
  public var canGoForward: Bool

  /// Creates the buttons' state.
  public init(back: String, forward: String, canGoBack: Bool, canGoForward: Bool) {
    self.back = back
    self.forward = forward
    self.canGoBack = canGoBack
    self.canGoForward = canGoForward
  }
}
