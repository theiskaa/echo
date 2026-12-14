import SwiftUI

/// The rail beside a visit's picture where the page gives the picture more room that way (``StageStand``): the bar's
/// controls and the keys row's keys in two columns, one key's cell each.
enum RailLayout {
  /// How many keys stand across the rail.
  static let columns = 2
  /// Between the rail and the picture's room.
  static let gap = WindowChrome.cardInset
  /// The rail's cards from its sides.
  static let side = Spacing.xs
  /// The rail's top and foot from the page's.
  static let inset = Spacing.s
  /// Between the rail's parts, top to bottom.
  static let spacing = Spacing.xs
  /// Between the two ways out at the rail's top.
  static let waysOutGap = Spacing.s
  /// About how far down the system's bar reaches over a visit's page, which the picture's room starts under where the
  /// bar shows: what the rule weighs the rail against.
  static let barReach: CGFloat = 78
  /// How much more of the picture the rail must give for it to stand: at least this many times the area.
  static let gain: CGFloat = 1.15
  /// The shape of Mac the rule weighs the two by, a MacBook's 16:10, so the choice never changes with the display
  /// shown.
  static let usualDisplay = CGSize(width: 16, height: 10)
  /// How much of the picture's room the panel of the Mac's commands beside the rail spans.
  static let panelShare: CGFloat = 0.7
  /// The largest text size the rail takes outside its keys, its ways out, the Mac's name, the way to point and Take
  /// Control, as the system's bar takes no larger: past it the glyphs outgrow their round buttons and the name is cut
  /// to its first letter. A long press shows each large instead.
  static let largestText = DynamicTypeSize.xxxLarge

  /// The rail's width at the person's text size: two keys' cells, their card's padding, and the card's sides.
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its width.
  static func width(key: CGFloat) -> CGFloat {
    CGFloat(columns) * KeyRowFit.key(key) + KeyRowLayout.padding * 2 + side * 2
  }
}
