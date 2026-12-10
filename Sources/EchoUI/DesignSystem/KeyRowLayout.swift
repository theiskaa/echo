import SwiftUI

/// The keys row's sizes. Only iOS draws the row, so each is iOS's alone, chosen to be right at a phone's width too.
enum KeyRowLayout {
  /// A key at the default text size, across and down: the touch minimum, which no key goes under.
  static let key: CGFloat = 44
  /// The most a key grows with the person's text, at the largest sizes: half again the minimum, so a phone's row still
  /// holds More, Esc and the modifiers.
  static let keyMost: CGFloat = 64
  /// What a key's size grows with: the text style of its glyphs.
  static let keyGrowth = Font.TextStyle.title3
  /// The largest text size the row's words and glyphs take: past it a key has stopped growing, and they would not fit.
  static let largestText = DynamicTypeSize.accessibility1
  /// Between two keys.
  static let gap: CGFloat = 4
  /// Inside the row's edge, around its keys.
  static let padding: CGFloat = 4
  /// A key's corner.
  static let keyCorner: CGFloat = 12
  /// The row's corner: a key's and the row's padding, so the two curves run side by side.
  static let corner = keyCorner + padding
  /// How far in from a key's sides its word sets, two lines at most, as "page" over "down".
  static let wordInset: CGFloat = 3
  /// How far in from the arrow pad's edges its chevrons sit.
  static let padInset: CGFloat = 5
  /// The ring round a modifier held for the next key, in the accent, so once differs from locked in kind as well as
  /// in hue.
  static let onceRing: CGFloat = 2
}
