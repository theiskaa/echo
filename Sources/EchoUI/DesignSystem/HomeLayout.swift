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

  /// The text style Echo's name grows with beside its mark at the bar's leading side, and the mark's height there at
  /// the default text size: the cap height of SF Pro's title 2, 22 pt × 0.705.
  static let lockupGrowth = Font.TextStyle.title2
  static let lockupCapHeight: CGFloat = 15.5
  /// Between the mark and the name.
  static let lockupGap = Spacing.s
  /// The largest text size the lockup grows to: title 2 at 30 pt, as tall as the bar's own buttons hold with room to
  /// spare, so it is never cut.
  static let lockupLargest = DynamicTypeSize.xxxLarge
  /// How wide the list's column stands beside the page: as wide as its bar's row needs in a window, where the row also
  /// holds the window's controls, so the lockup, Add and Settings, and the sidebar's button all stay in it. Measured on
  /// iPadOS 27.2: the controls 72 in from the column's side, the lockup 86, Add and Settings 102, the sidebar's button
  /// 44, and the bar's gaps and margin, 334 in all; the system's own 320 left Add and Settings in its More menu.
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

  /// How far Echo's lockup stands in from its place in the bar, so it starts where the list's column does: on a phone
  /// held sideways and in a wide window the column stands centred, far in from the bar's leading side.
  ///
  /// - Parameters:
  ///   - column: Where the list's column starts across the window.
  ///   - place: Where the bar's place for the lockup starts across the window.
  /// - Returns: The inset; none where the column starts before the place.
  static func lockupInset(column: CGFloat, place: CGFloat) -> CGFloat {
    max(.zero, column - place)
  }

  /// Whether the list's bar draws the glass under Add a Mac and Settings itself, and its own Hide Sidebar after them in
  /// a glass of its own: on iPadOS 26, where the list beside the page stands on a card of glass and the system draws
  /// the bar's buttons there as bare symbols far apart. From iPadOS 27 the system draws them in glass, as it does one
  /// column wide on any version.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: True on iPadOS 26 with the list beside the page.
  static func barDrawsGlass(oneColumn: Bool) -> Bool {
    if #available(iOS 27, *) {
      return false
    }
    return Platform.pick(mac: false, mobile: !oneColumn)
  }

  /// A button in the glass the list's bar draws itself, across and down: as the system's bar draws them on the card,
  /// whose top is the bar's.
  static let barButton: CGFloat = 36
  /// Between Add a Mac and Settings' capsule and Hide Sidebar's circle, as the system stands its own apart.
  static let barGap = Spacing.s
  /// How far down the lockup and the bar's buttons stand where the list is a card, so they keep as far off its top as
  /// off its side.
  static let barDrop = Spacing.s
  /// How far in from the bar's trailing end its glass stands where the list is a card, so Hide Sidebar ends where the
  /// rows do.
  static let barTrailing = Spacing.m
  /// Where Show Sidebar stands in the page's bar while the list is hidden: at its leading end, where the system's own
  /// stands.
  #if os(iOS)
    static var showListPlacement: ToolbarItemPlacement { .topBarLeading }
  #else
    static var showListPlacement: ToolbarItemPlacement { .navigation }
  #endif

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
