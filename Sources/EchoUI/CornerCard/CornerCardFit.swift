/// How a corner card fits the room it is given: its buttons beside its words, or on a row under them for a room too
/// narrow for both side by side; and its words whole, or shorter for a room too small for them whole.
public struct CornerCardFit: Equatable, Sendable {
  /// Whether its buttons stand on a row under its words.
  public var stacked: Bool
  /// Whether its words are shorter: its line on one line, cut short, without its detail, its text no larger than
  /// ``CornerCardLayout/shortLargestText``.
  public var short: Bool

  /// Its words whole, its buttons beside them.
  public static let whole = CornerCardFit(stacked: false, short: false)
  /// Its words whole, its buttons under them.
  public static let stacked = CornerCardFit(stacked: true, short: false)

  /// The same, with its words shorter.
  public var shortened: CornerCardFit {
    CornerCardFit(stacked: stacked, short: true)
  }
}
