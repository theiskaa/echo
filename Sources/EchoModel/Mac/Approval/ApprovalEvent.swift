/// What the person at the shared Mac does with the prompt.
public enum ApprovalEvent: Equatable, Sendable {
  /// Turns "Let it control this Mac" on or off.
  case letControl(Bool)
  /// Turns "Remember this Mac" on or off.
  case remember(Bool)
  /// Turns "Let it hear this Mac" on or off.
  case letHear(Bool)
  /// Turns "Let it unlock this Mac" on or off.
  case letUnlock(Bool)
  /// Allows the Mac asking.
  case allow
  /// Doesn't allow it.
  case deny
}
