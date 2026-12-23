/// A row of the panel the keyboard and the pointer can light: a Mac, by its `choiceID`, or one of those under the Macs.
/// Its own type, so no Mac's address can be taken for Settings or Quit.
public enum PanelRow: Hashable, Sendable {
  /// A Mac, by its `choiceID`, so it stays lit as it answers at another address.
  case mac(String)
  /// Open Echo.
  case openEcho
  /// Pair iPhone or iPad….
  case pairCode
  /// Settings….
  case settings
  /// Checks for a newer Echo.
  case checkUpdates
  /// Quit Echo.
  case quit
}
