/// A part of the keys row the person places keys in.
public enum KeyRowPart: CaseIterable, Hashable, Sendable {
  /// The left card, which stays at the row's leading end.
  case left
  /// The middle, which scrolls where its keys don't fit.
  case middle
  /// More's tray, one tap away.
  case more
}
