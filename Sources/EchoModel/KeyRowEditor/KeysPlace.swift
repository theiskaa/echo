/// Where the keys the person arranges in Customize Keys stand.
public enum KeysPlace: CaseIterable, Hashable, Sendable {
  /// On the keys row: its left card, its middle and the favorites.
  case row
  /// At the two sides of full screen, which has no middle: ``KeyRowPart/left`` is then the tools' side, Actions and up
  /// to two more over More, the arrows and the keyboard's key, and ``KeyRowPart/middle`` the keys' side.
  case sides
}
