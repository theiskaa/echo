/// What a tap on a Mac's row does on the home while the window is one column wide, which the row's end shows: a pill
/// with a word, a chevron, or a spinner.
public enum HomeRowAction: Equatable, Sendable {
  /// Opens the Mac, under the pill's word: "Open", "Switch", "Pair" or "Check…".
  case open(String)
  /// Shows the Mac's page, which says what to do.
  case page
  /// Shows the visit being opened, where it stands.
  case busy
}
