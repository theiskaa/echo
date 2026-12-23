/// How the person leaves Setup.
public enum SetupChoice: Equatable, Sendable {
  /// Closes it for good, with something still left to allow.
  case later
  /// Closes it for good, with nothing left, and opens the main window.
  case done
}
