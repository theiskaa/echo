import SwiftUI

/// The home on iOS: its sections down the list, the card of the Mac open here, and a Mac's row. One value serves every
/// room where the rooms' own differ by a point or two.
enum HomeLayout {
  /// From the list's sides to its sections.
  static let inset = Spacing.l
  /// Between the home's sections.
  static let sectionGap = Spacing.xl
  /// Between a section's heading and what stands under it.
  static let headingGap = Spacing.s
  /// How far a heading and the hint stand in from their section's sides.
  static let headingInset = Spacing.l
  /// From the open card's and a row's sides to what they hold.
  static let cardInset = Spacing.m
  /// Above and below what the open card holds.
  static let cardRise: CGFloat = 10
  /// Between a tile or the picture, the words, and what stands at the end.
  static let gap = Spacing.m
  /// The least a row takes down.
  static let row: CGFloat = 68
  /// A row's tile, its corner and its symbol.
  static let tile: CGFloat = 44
  static let tileCorner: CGFloat = 12
  static let tileIcon: CGFloat = 22
  /// The corner of a row that stands alone, each chosen by itself, with room for the list and the page.
  static let rowCorner: CGFloat = 18
  /// The picture's place in the open card, in a card at least ``wideCard`` wide and in a narrower one.
  static let picture = CGSize(width: 96, height: 60)
  static let pictureNarrow = CGSize(width: 84, height: 52)
  static let wideCard: CGFloat = 340
  /// The Mac's symbol in the picture's place.
  static let pictureIcon: CGFloat = 26
  /// How faded the picture's place is while the visit reconnects, and a row's tile and words for a Mac out of reach.
  static let dimmed = 0.5

  /// The text style Echo's name grows with beside its mark, the bar's title, and the mark's height there at the
  /// default text size: the bar's own title, the headline at 17 pt, and its cap height, 17 pt × 0.705.
  static let lockupGrowth = Font.TextStyle.headline
  static let lockupCapHeight: CGFloat = 12
  /// Between the mark and the name.
  static let lockupGap = Spacing.xs + Spacing.xxs
  /// The largest text size the lockup grows to, as the bar's own title stops growing: the headline at 23 pt, which
  /// the bar's row holds with room to spare, so it is never cut.
  static let lockupLargest = DynamicTypeSize.xxxLarge
  /// How wide the list's column stands beside the page: as wide as its bar's row needs in a window, where the row also
  /// holds the window's controls before Settings, so the lockup stands centred clear of both ends. Measured on iPadOS
  /// 26.5 in a window: the controls and Settings take the row's first 101 points, Add a Mac and the sidebar's button
  /// its last 112, and the lockup between them is 63 wide.
  static let listColumn: CGFloat = 344
  /// The app's icon over what the home says while it knows no Mac.
  static let emptyIcon: CGFloat = 72
  /// Above and below the home's sections.
  static let listPadding = Spacing.s
  /// The home with no Mac stands its words beside its steps and buttons in a room wider than tall and lower than
  /// this, as on a phone held sideways, so the buttons are in sight without a scroll.
  static let emptyLowRoom: CGFloat = 480
  /// The words' side of the home with no Mac, when they stand beside its steps and buttons.
  static let emptyBeside: CGFloat = 260
  /// How wide the home's column may grow while its words stand beside its steps and buttons.
  static let emptyWideColumn: CGFloat = 760

  /// How far above its place the open card starts as it comes in.
  static let cardEntrance: CGFloat = -8

  /// The size of the picture's place in the open card.
  ///
  /// - Parameter card: The card's width.
  /// - Returns: The size.
  static func picture(in card: CGFloat) -> CGSize {
    card >= wideCard ? picture : pictureNarrow
  }

  /// Whether the home with no Mac stands its words beside its steps and buttons, rather than over them.
  ///
  /// - Parameter room: The list's size.
  /// - Returns: True in a room wider than tall and lower than ``emptyLowRoom``.
  static func emptySideBySide(in room: CGSize) -> Bool {
    room.width > room.height && room.height < emptyLowRoom
  }

  /// How tall the home with no Mac stands, so its button sits at the foot of the list's room, at the thumb.
  ///
  /// - Parameter room: The list's height.
  /// - Returns: The height, inside the list's padding.
  static func emptyHeight(in room: CGFloat) -> CGFloat {
    max(.zero, room - listPadding * 2)
  }

  /// Where the line between two rows that share a card starts: past the tile, under the words.
  ///
  /// - Parameter tileScale: How much the tile has grown with text.
  /// - Returns: The line's inset from the card's leading side.
  static func lineInset(tileScale: CGFloat) -> CGFloat {
    cardInset + tile * tileScale + gap
  }
}
