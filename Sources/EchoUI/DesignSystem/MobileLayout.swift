import SwiftUI

/// The sizes of what only iOS draws: a page of one column of sections down the page's ground, as the page for adding a
/// Mac and Settings' pages are, the bar at a sheet's top, a row's count, a section's icon, a choice drawn as tiles, and
/// the card that says what the device saves.
enum MobileLayout {
  /// The most the column takes across.
  static let column: CGFloat = 600
  /// From the top of the page's room to the column.
  static let columnTop: CGFloat = 40
  /// Between the column's parts.
  static let sectionGap: CGFloat = 28
  /// The most the field for this device's name takes across over Open on a Mac's page: as wide as Open at its least.
  static let nameField = ControlLayout.pageButtonMinWidth
  /// Around a sheet's bar: nearer the sheet's top and sides than a column is, with more under it than over it.
  static let sheetBarInset = EdgeInsets(top: Spacing.m, leading: 14, bottom: Spacing.l, trailing: 14)
  /// A count's badge at a row's end: its words' inset in its capsule.
  static let badgeInset = EdgeInsets(top: Spacing.xxs, leading: Spacing.s, bottom: Spacing.xxs, trailing: Spacing.s)
  /// A section's icon before its row's name, as on Settings' first page: its side and its symbol's size, which grow
  /// with text; the light rim's line; the glow of its colour under it, how strong, how soft and how far down; how
  /// strong its symbol's lesser parts are, as a laptop's screen or the disc round an i; and how strong the hairline
  /// shadow under the symbol is.
  static let icon: CGFloat = 29
  static let iconSymbol: CGFloat = 15
  static let iconRim: CGFloat = 1
  static let iconGlow = 0.3
  static let iconGlowRadius: CGFloat = 3
  static let iconGlowDrop: CGFloat = 1.5
  static let iconSymbolSoft = 0.5
  static let iconSymbolShadow = 0.18
  /// A choice drawn as tiles, as Pointing's: a tile's least height, the room over and under its scene where text
  /// grows the scene past that height, its corner, the ring round the one chosen, the gap between the tiles and under
  /// each to its name, and the tiles' inset in their group.
  static let choiceTile: CGFloat = 72
  static let choiceSceneInset = Spacing.m
  static let choiceRadius: CGFloat = 12
  static let choiceRing: CGFloat = 2
  static let choiceGap = Spacing.m
  static let choiceCaptionGap = Spacing.s
  static let choiceInset = EdgeInsets(top: Spacing.l, leading: Spacing.l, bottom: Spacing.m, trailing: Spacing.l)
  /// A way to point as a tile's scene draws it (``PointingScene``): the scene's size, which grows with text; the
  /// screen's corner; the symbols on the screen, their size and the gap between two; and the trackpad under the
  /// screen, its corner, the gap over it, and the fingertip on it.
  static let scene = CGSize(width: 64, height: 50)
  static let sceneRadius: CGFloat = 6
  static let sceneSymbol: CGFloat = 22
  static let sceneSymbolGap = Spacing.s
  static let scenePad = CGSize(width: 28, height: 13)
  static let scenePadRadius: CGFloat = 4
  static let scenePadGap: CGFloat = 4
  static let scenePadTouch: CGFloat = 5
  /// The card the saving mark opens: the most it takes across, and at an accessibility text size, its inset, and the
  /// gaps between its title, its lines and its switch, and between two lines.
  static let savingCard: CGFloat = 340
  static let savingCardWide: CGFloat = 560
  static let savingCardInset = Spacing.xl
  static let savingCardGap = Spacing.l
  static let savingLineGap = Spacing.xs
}
