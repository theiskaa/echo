import SwiftUI

/// The command palette's sizes: as a sheet it takes All Keys' rows and gaps, so the two read as one family; as a card
/// it stands in the window's upper third, as wide as Spotlight's, on the glass of Echo's cards.
enum PaletteLayout {
  /// The card's width, centred in the window.
  static let cardWidth: CGFloat = 620
  /// The most room the card's rows take; less where the window is short. Fewer rows take only their own room, so the
  /// card closes up under its field, which stays put.
  static let cardRows: CGFloat = 420
  /// The least room the card's rows keep while the window has it, eaten into the gap under the card first: a few rows.
  static let leastCardRows: CGFloat = 180
  /// The share of the room left over above and under the card that stands above it: a third, so the card stands in
  /// the window's upper third, as Spotlight's does.
  static let aboveShare: CGFloat = 1.0 / 3.0
  /// The least gap between the card and the room's top and foot: clear of the window's bar, which stands in the room
  /// the card is laid out in, as a sheet's dim covers it too.
  static let leastTop: CGFloat = 60
  /// The card's corners and glass: the files card's, Echo's card over a picture.
  static let cardRadius = Radius.cornerCard
  /// Between the card's sides and the selection's highlight, so the highlight's corners follow the card's.
  static let cardEdge = Spacing.s
  /// Before everything in the card, from its sides: the field's glyph, the rows' symbols, the hints and, at the
  /// trailing end, the clear button and the rows' keys, all on two edges.
  static let cardInset = cardEdge + Spacing.m
  /// The selection's highlight on the card: concentric with the card, as far in as ``cardEdge``.
  static let highlightRadius = cardRadius - cardEdge
  /// The largest text size a row's symbol grows to, the last before the accessibility sizes: past it the names take
  /// the room.
  static let largestSymbolType = DynamicTypeSize.xxxLarge
  /// The card's rows' place while nothing matches what was typed: room for the one line saying so.
  static let noMatchHeight: CGFloat = 96
  /// Above and under a row's words on the card, so a reason under a name has room.
  static let cardRowPadding = Spacing.xs + Spacing.xxs
  /// A row's words on the card at least, so with ``cardRowPadding`` a row of one line stands ``rowHeight``.
  static let cardRowWords = rowHeight - cardRowPadding * 2
  /// The least a line stands on the card's list, so a section's title takes only its own room.
  static let cardLeastLine = Spacing.l
  /// Above a section's title on the card, apart from the rows before it, and under it, close to its own.
  static let headerAbove = Spacing.m
  static let headerUnder = Spacing.xs
  /// Before a section's title on the card: at the symbols' edge, as Spotlight's.
  static let headerInset = cardInset + Spacing.s
  /// Above the first row and under the last on the card, so the highlight never touches the lines around the list.
  static let listMargin = Spacing.xs
  /// The search field's height in a sheet.
  static let fieldHeight: CGFloat = 40
  /// Between a sheet's sides and its groups, and its search field, which is as wide as they are.
  static let sheetMargin = Spacing.l
  /// Inside a sheet's group and its search field, before the symbols' column and after the keys and the clear button,
  /// so the field's glyph and words stand over the rows' symbols and names.
  static let sheetInset = Spacing.l
  /// The card's search field's height, flush along the card's top as Spotlight's.
  static let cardFieldHeight: CGFloat = 52
  /// Above and under the hints at the card's foot.
  static let hintsPadding = Spacing.s
  /// The column a row's symbol stands in: as wide as a key's face beside its name in All Keys, so every title starts
  /// at the same edge.
  static let symbol = KeyRowLayout.mark
  /// Between a row's symbol, its words and its keys: All Keys' gap.
  static let rowGap = FormLook.rowGap
  /// The least a row stands: a finger's height, as a list's row on iOS and All Keys' rows.
  static let rowHeight: CGFloat = 44
  /// Between a row's name and the reason under it.
  static let reasonGap = Spacing.xxs
  /// How small the card is as it comes: a touch, from its top, so it reads as settling under the window's bar.
  static let cardScale: CGFloat = 0.98

  /// How far under the room's top the card stands, and how much room its rows take, the whole card within the room:
  /// its rows as tall as the room leaves them with ``leastTop`` above and under, up to ``cardRows``; in a short room
  /// they keep up to ``leastCardRows`` from the gap under the card, then give way, as with a keyboard up and large
  /// text. Above it a third of what is left over, never under ``leastTop`` while there is room for it.
  ///
  /// - Parameters:
  ///   - room: The room's height, clear of the bars and a keyboard.
  ///   - chrome: The card's height without its rows: its field and its hints.
  /// - Returns: The gap above the card and its rows' height.
  static func card(room: CGFloat, chrome: CGFloat) -> (top: CGFloat, rows: CGFloat) {
    let spare = max(room - chrome - leastTop, .zero)
    let rows = min(cardRows, max(spare - leastTop, min(leastCardRows, spare)))
    let left = max(room - chrome - rows, .zero)
    return (min(max(leastTop, left * aboveShare), left), rows)
  }
}
