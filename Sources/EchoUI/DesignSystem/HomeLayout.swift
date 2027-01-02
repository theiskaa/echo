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
  /// From the open card's and a row's sides to what they hold, and from a section's sides to its heading, so the
  /// headings, the tiles under them and Echo's mark over them start on one edge.
  static let cardInset = Spacing.l
  /// Above and below what the open card holds.
  static let cardRise: CGFloat = 10
  /// Between a tile or the picture, the words, and what stands at the end.
  static let gap = Spacing.m
  /// The least a row takes down.
  static let row: CGFloat = 68
  /// The least above and below what a row holds.
  static let rowRise = Spacing.m
  /// How far a touch may move on a row and still tap it: past the 10 points from which iOS scrolls, so a scroll takes
  /// its touch first, and past what a finger wanders in a tap.
  static let tapReach: CGFloat = 24
  /// A row's tile, its corner and its symbol.
  static let tile: CGFloat = 44
  static let tileCorner: CGFloat = 12
  static let tileIcon: CGFloat = 22
  /// The most lines a Mac's name takes in its row, where text isn't at an accessibility size: enough to tell two long
  /// names apart beside Switch on the narrowest phone.
  static let nameLines = 2
  /// The corner of a row that stands alone, each chosen by itself, with room for the list and the page.
  static let rowCorner: CGFloat = 20
  /// The picture's place in the open card, in a card at least ``wideCard`` wide and in a narrower one.
  static let picture = CGSize(width: 96, height: 60)
  static let pictureNarrow = CGSize(width: 84, height: 52)
  static let wideCard: CGFloat = 340
  /// The Mac's symbol in the picture's place.
  static let pictureIcon: CGFloat = 26
  /// The sign on the picture's corner that a tap shows the visit large, a dark circle, and from it to the corner.
  static let pictureSign: CGFloat = 22
  static let pictureSignInset = Spacing.xs
  /// How faded the picture's place is while the visit reconnects, and a row's tile and words for a Mac out of reach.
  static let dimmed = 0.5

  /// The text style Echo's name grows with beside its mark, the bar's title at its leading end, and the mark's height
  /// there at the default text size: larger than the bar's own title, the second title at 22 pt, and its cap height,
  /// 22 pt × 0.705.
  static let lockupGrowth = Font.TextStyle.title2
  static let lockupCapHeight: CGFloat = 15.5
  /// Between the mark and the name.
  static let lockupGap = Spacing.xs + Spacing.xxs
  /// The largest text size the lockup and Add a Device grow to, as the bar's own title stops growing: the second title
  /// at 26 pt, which the bar's row holds, so it is never cut.
  static let lockupLargest = DynamicTypeSize.xxLarge
  /// How wide the list's column stands beside the page: as wide as its bar's row needs in a window, where the row
  /// holds the window's controls and the lockup at its leading end, and the scan button, where the list outgrows its
  /// room, Settings and the sidebar's button at its trailing end.
  static let listColumn: CGFloat = 344

  /// How wide the list's column stands beside the page now: ``listColumn``, or with the window folded down its middle,
  /// up to the middle of the fold, so the list has one half and the page the other.
  ///
  /// - Parameter fold: The span a fold takes of the window's width, or nil for none.
  /// - Returns: The width.
  static func listColumn(clear fold: ClosedRange<CGFloat>?) -> CGFloat {
    fold.map { max(listColumn, ($0.lowerBound + $0.upperBound) / 2) } ?? listColumn
  }

  /// Add a Device, floating at the foot of the list's room at its trailing side: its side at the default text size.
  static let addButton: CGFloat = 56
  /// The card of the Mac opened last: its padding above and below, in from its sides as a row's content is
  /// (``cardInset``), its corner, its tile, the tile's corner, which runs parallel to the card's, and symbol, and the
  /// button at its corner that opens the Mac's menu.
  static let cardPadding = Spacing.l
  static let cardCorner: CGFloat = 28
  static let cardTile: CGFloat = 60
  static let cardTileCorner = cardCorner - cardPadding
  static let cardTileIcon: CGFloat = 32
  static let cardMore: CGFloat = 32
  /// What to check on a Mac that didn't answer, on that card: the column its symbols are centred in, the widest of them
  /// and a little more, and the least a line stands tall.
  static let checkSymbol: CGFloat = 28
  static let checkRow: CGFloat = 44
  /// The info button at the end of a Mac's row, as wide as tall, and from it to the row's end.
  static let info: CGFloat = 44
  static let infoInset = Spacing.xs
  /// Round the circle of the button that shares a step's link, to the ``info`` it takes a finger in.
  static let shareMargin = (info - cardMore) / 2
  /// The least a card's button's words shrink to, of their size, where text is at an accessibility size and the card
  /// is as narrow as the sidebar: enough for Try Again on one line.
  static let buttonLeastScale: CGFloat = 0.5
  /// The widest a card's button stands as wide as the card; past it the button is as wide as its words.
  static let watchFillsBelow: CGFloat = 500
  /// The narrowest list in which the card stands beside the other Macs, the card taking the leading half.
  static let cardBesideFrom: CGFloat = 700
  /// How wide the list's column may grow with the card beside the other Macs.
  static let besideColumn: CGFloat = 960
  /// How far Add a Device stands up from the foot of the list's room, which is above the home indicator.
  static let addLift = Spacing.s
  /// The least room kept between the list's end and that button, so the last row, its info button at the same side,
  /// stands clear of it once the list is scrolled to its end, in any room and at any text size.
  static let addGap = Spacing.m
  /// The least gap kept between Add a Device and a fold or a camera the display reserves.
  static let reservedGap = Spacing.m
  /// In from the home's column to the words of the home with no Mac, so a line of them never touches its sides.
  static let introInset = Spacing.xxl
  /// Above and below the buttons at the foot of the home with no Mac.
  static let footTop = Spacing.m
  static let footBottom = Spacing.l
  /// Above and below the home's sections.
  static let listPadding = Spacing.s
  /// The home with no Mac stands its words and buttons beside its steps in a room wider than tall and lower than
  /// this, as on a phone held sideways, so the buttons are in sight without a scroll.
  static let emptyLowRoom: CGFloat = 480
  /// The least width such a room has, so the steps keep room beside the words: a phone held sideways, never the
  /// sidebar. A Mac's page in a low room stands in two columns from the same width.
  static let emptyWideRoom: CGFloat = 600
  /// The words' side of the home with no Mac, when they stand beside its steps, and the Mac's side of its page, when
  /// it stands beside everything else about it.
  static let emptyBeside: CGFloat = 280
  /// How wide the home's column may grow while its words stand beside its steps.
  static let emptyWideColumn: CGFloat = 760

  /// How wide what the list will hold stands, in the middle of the list beside the welcome, at the default text size:
  /// two lines of about one length.
  static let waitsWidth: CGFloat = 180
  /// Echo's icon over the welcome on the page beside the list.
  static let welcomeIcon: CGFloat = 72

  /// Over the tile on a Mac's page, at the least; and the height the tallest of its pages takes at the default text
  /// size, which says how far down the page starts in a taller room (``pageTop(in:)``).
  static let pageTopLeast = Spacing.xxl
  static let pageStands: CGFloat = 690

  /// How far above its place the open card starts as it comes in.
  static let cardEntrance: CGFloat = -8

  /// The size of the picture's place in the open card.
  ///
  /// - Parameter card: The card's width.
  /// - Returns: The size.
  static func picture(in card: CGFloat) -> CGSize {
    card >= wideCard ? picture : pictureNarrow
  }

  /// Whether the home with no Mac stands its words and buttons beside its steps, rather than over them.
  ///
  /// - Parameter room: The list's size.
  /// - Returns: True in a room wider than tall, at least ``emptyWideRoom`` wide and lower than ``emptyLowRoom``.
  static func emptySideBySide(in room: CGSize) -> Bool {
    room.width >= emptyWideRoom && room.width > room.height && room.height < emptyLowRoom
  }

  /// Where a Mac's page starts in its room: at the top on a phone, and further down in a taller room, by the room alone
  /// and never by what the page says, so its tile, its name and its button stay where they are as the news changes.
  ///
  /// - Parameter room: The page's room.
  /// - Returns: The space over the page's tile.
  static func pageTop(in room: CGFloat) -> CGFloat {
    max(pageTopLeast, (room - pageStands) / 2)
  }

  /// How tall the home with no Mac stands: the list's room over what stands at its foot.
  ///
  /// - Parameters:
  ///   - room: The list's height.
  ///   - floating: The height what stands at the room's foot takes there; zero with nothing.
  /// - Returns: The height, inside the list's padding.
  static func emptyHeight(in room: CGFloat, floating: CGFloat = .zero) -> CGFloat {
    max(.zero, room - floating - listPadding * 2)
  }

  /// How far Echo's lockup stands in from its place in the bar, so it starts where what the list's cards and rows
  /// hold does, ``cardInset`` in from the column: on a phone held sideways and in a wide window the column stands
  /// centred, far in from the bar's leading side.
  ///
  /// - Parameters:
  ///   - column: Where the list's column starts across the window.
  ///   - place: Where the bar's place for the lockup starts across the window.
  /// - Returns: The inset; none where the cards' content starts before the place.
  static func lockupInset(column: CGFloat, place: CGFloat) -> CGFloat {
    max(.zero, column + cardInset - place)
  }

  /// The home's own round buttons in the bar, where a low room or a long list puts the scan button beside Settings:
  /// the side of what each holds, which the system's glass stands 7 pt around, so it is as large as the bar's own 44 pt
  /// button (measured on iOS 27.2); how far apart they stand, as the bar stands two of its own; and the text size they
  /// keep, as the bar's own buttons keep theirs.
  static let barButton: CGFloat = 30
  /// The same for Settings alone beside a clock in the bar's row, where the bar's own button is 48 pt (folded iPhone
  /// Duo, iOS 27.2).
  static let barButtonBesideClock: CGFloat = 34
  static let barGap = Spacing.m
  static let barText = DynamicTypeSize.large

  /// The room the home's own buttons in the bar may be drawn in from the end of their place: from where the list's
  /// column ends to where the window does, which the bar's place ends within. The bar keeps that much before them, so
  /// they take a touch wherever they are drawn.
  ///
  /// - Parameters:
  ///   - column: Where the list's column ends across the window.
  ///   - window: Where the window ends.
  /// - Returns: The room's width; none until the column is measured, and where it ends past the window.
  static func barRoom(column: CGFloat, window: CGFloat) -> CGFloat {
    column > .zero ? max(.zero, window - column) : .zero
  }

  /// How far the home's own buttons are drawn in from the end of their place in the bar, so they end where the list's
  /// column does: on a phone held sideways the column stands centred, far in from the bar's trailing side.
  ///
  /// - Parameters:
  ///   - column: Where the list's column ends across the window.
  ///   - place: Where the bar's place for the buttons ends across the window.
  ///   - room: How wide the room they may be drawn in is (``barRoom(column:window:)``).
  /// - Returns: The inset: none where the place ends before the column does, and never more than the room.
  static func barInset(column: CGFloat, place: CGFloat, room: CGFloat) -> CGFloat {
    min(room, max(.zero, place - column))
  }

  /// How far the system's glass stands round what a glass button holds, each way: the scan button, its side 56 pt, is
  /// 70 pt across (measured on iOS 27.2).
  static let glassAround: CGFloat = 7

  /// The height the floating scan button takes of the list's room, with the gap kept above it: its side, the glass
  /// round it, how far it stands up from the room's foot, and the gap.
  ///
  /// - Parameter side: The button's side, as it grows with text.
  /// - Returns: The height.
  static func addRoom(side: CGFloat) -> CGFloat {
    side + glassAround * 2 + addLift + addGap
  }

  /// Whether the scan button stands in the bar beside Settings rather than floating at the list's foot: in a
  /// low room, as on a phone held sideways, and where the list outgrows its room, as a long one does on a small screen
  /// or beside a page on a Duo, since floating it there would stand over a Mac's row and its info button. Where the
  /// list ends above the floating button it floats, under the thumb.
  ///
  /// - Parameters:
  ///   - lowRoom: Whether the room is low, as a phone's held sideways is.
  ///   - floating: The height the floating button takes of the room, with the gap kept above it; zero where it
  ///     never floats.
  ///   - list: The list's height, without its padding.
  ///   - room: The room's height; zero until it is measured.
  /// - Returns: Whether it stands in the bar.
  static func addInBar(lowRoom: Bool, floating: CGFloat, list: CGFloat, room: CGFloat) -> Bool {
    let outgrown = floating > .zero && room > .zero && list + listPadding * 2 > room - floating
    return lowRoom || outgrown
  }

  /// How far Add a Device stands in from the trailing side of the list's room: the list's inset, or further, so it
  /// keeps ``reservedGap`` clear of each place the display reserves, as the fold of a device partly open, that its
  /// place at the room's foot would come near; but for a fold across the room, which no step aside clears.
  ///
  /// - Parameters:
  ///   - side: The button's side.
  ///   - room: The list's room, inside its safe area.
  ///   - reserved: The places the display reserves, in the room's space, each with its margins, its leading side's
  ///     distance measured from the room's leading side.
  /// - Returns: The distance from the room's trailing side to the button's, never so far that the button leaves the
  ///   room's leading inset.
  static func addTrailing(side: CGFloat, in room: CGSize, clear reserved: [CGRect]) -> CGFloat {
    var trailing = inset
    var moved = true
    while moved {
      moved = false
      let place = CGRect(x: room.width - trailing - side, y: room.height - addLift - side, width: side, height: side)
        .insetBy(dx: -reservedGap, dy: -reservedGap)
      for region in reserved where region.height >= region.width && region.intersects(place) {
        let clear = room.width - region.minX + reservedGap
        if clear > trailing {
          trailing = clear
          moved = true
        }
      }
    }
    return min(trailing, max(inset, room.width - side - inset))
  }

  /// Where the line between two rows that share a card starts: under the words, past the tile, or at the tile's own
  /// side where the words stand under it.
  ///
  /// - Parameters:
  ///   - tileScale: How much the tile has grown with text.
  ///   - wordsUnder: Whether the words stand under the tile, as where text is at an accessibility size.
  /// - Returns: The line's inset from the card's leading side.
  static func lineInset(tileScale: CGFloat, wordsUnder: Bool) -> CGFloat {
    wordsUnder ? cardInset : cardInset + tile * tileScale + gap
  }

  /// The corner a Mac's row lights in as a finger presses it and lifts in as the finger holds it into its menu: one
  /// column wide, where the rows share a card, the card's own, so a row under a finger is never a square in a rounded
  /// card; beside the page, where each row stands alone, the row's own.
  ///
  /// - Parameter oneColumn: Whether the list is one column wide.
  /// - Returns: The corner.
  static func pressCorner(oneColumn: Bool) -> CGFloat {
    oneColumn ? Radius.group : rowCorner
  }

  /// Whether a card's button stands as wide as the card: in a narrow card, as on a phone held upright.
  ///
  /// - Parameter card: The card's width.
  /// - Returns: Whether it fills.
  static func watchFills(in card: CGFloat) -> Bool {
    card < watchFillsBelow
  }

  /// Whether the card stands beside the other Macs, taking the leading half: in a wide list, as one column wide on an
  /// iPad, on a phone held sideways, or on an open iPhone Duo; never in the sidebar.
  ///
  /// - Parameter room: The list's width.
  /// - Returns: Whether it stands beside them.
  static func cardBeside(in room: CGFloat) -> Bool {
    room >= cardBesideFrom
  }

  /// The gap between the card and the other Macs standing beside it: wide enough to keep both clear of a fold that
  /// divides the display, as on an iPhone Duo partly open, so nothing stands on the hinge.
  ///
  /// - Parameter divisions: The places the display reserves where it divides, with their margins, in the list's room.
  /// - Returns: The gap.
  static func besideGap(clear divisions: [CGRect]) -> CGFloat {
    let folds = divisions.filter { $0.height > $0.width }
    let widest = folds.map(\.width)
    return max(sectionGap, widest.max() ?? .zero)
  }
}
