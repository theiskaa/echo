import SwiftUI

/// A choice drawn as tiles, as Pointing's, and the scene each tile draws.
enum PointingLayout {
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
}
