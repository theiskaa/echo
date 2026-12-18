/// Which of the two shows while the window has room for both: the list of Macs, and the page beside it. A window one
/// column wide shows one of them whatever this says (``MobileFront``).
public enum MobileColumns: Equatable, Sendable {
  /// The list and the page, the list beside the page or over it.
  case both
  /// The page alone, under the system's button that brings the list back over it.
  case page
}
