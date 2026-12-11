/// How the keys row lays out at its width: every key on one glass, or a middle that scrolls between fixed cards.
public enum KeyRowMode: Equatable, Sendable {
  /// Every key fits: nothing scrolls.
  case fits
  /// Three cards: the left card's keys, the middle scrolling, the right card's keys.
  case threeCards
  /// Two cards: the left card's keys lead the middle's, which scrolls, then the right card's.
  case twoCards
}
