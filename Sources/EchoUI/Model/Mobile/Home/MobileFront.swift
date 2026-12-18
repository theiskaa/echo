/// Which of the two is in front while the window is one column wide: the list of Macs, or the page beside it. A window
/// with room for both shows both, whichever it is.
public enum MobileFront: Equatable, Sendable {
  /// The list of Macs.
  case list
  /// The page of the row chosen, or a visit under its bar.
  case page
}
