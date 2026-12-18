import SwiftUI

/// The command palette's sizes, after Rex's: an opaque panel hung near the room's top, on a phone just under the status
/// bar and as wide as the screen less a margin; its search field inside it, as tall as a row; rows of a symbol and
/// words at a list's density. On a Mac, Rex's Mac panel's: 13 pt words in 28 pt rows, with a symbol's column added.
enum PaletteLayout {
  /// The panel's width where the room is wide: about Rex's panel on the Mac, grown from its 13 pt words to the body's;
  /// on a Mac, Rex's 330 pt with the symbols' column and its gap.
  static let width: CGFloat = Platform.pick(mac: 400, mobile: 460)
  /// Under this room width the panel takes the room's width less ``edge`` each side, hangs under its top, and has a
  /// round close button beside its field, as on a phone or an iPad's narrow window; never on a Mac, whose window is
  /// never narrower than its least.
  static let compactUnder: CGFloat = Platform.pick(mac: MainLayout.leastSize.width, mobile: 520)
  /// Between the panel and the room's sides on a narrow room, its top on one, and its foot everywhere.
  static let edge = Spacing.s
  /// How far down a wide room the panel hangs, as a share of the room's height: Rex's hangs about a seventh down.
  static let topShare: CGFloat = 1.0 / 8.0
  /// Inside the panel, around its field and its rows, so the field and the highlight stand concentric with it.
  static let inset = Spacing.s
  /// The field's height and a row's least: Rex's iPhone row, so the field is no larger than what it finds; Rex's Mac
  /// row on a Mac.
  static let row: CGFloat = Platform.pick(mac: 28, mobile: 40)
  /// The panel's corners on a wide room, and on a narrow one, where its field, the round close button and the lit row
  /// are capsules: a row's half height and the inset, so all three stand concentric with the panel.
  static let radius: CGFloat = Platform.pick(mac: 18, mobile: 22)
  static let compactRadius = row / 2 + inset
  /// Inside the field and a row: before the symbols' column, and after the keys and the clear button.
  static let rowInset = Platform.pick(mac: Spacing.s, mobile: Spacing.m)
  /// The column every symbol stands in, the field's glyph included, so the names start on one edge.
  static let symbol: CGFloat = Platform.pick(mac: 18, mobile: 24)
  /// Between a row's symbol and its words, and its words and its keys.
  static let rowGap = Platform.pick(mac: Spacing.s, mobile: Spacing.m)
  /// Above and under a row's words, so a name that wraps at the largest text sizes has room.
  static let rowPadding = Platform.pick(mac: Spacing.xs, mobile: Spacing.xs + Spacing.xxs)
  /// Above a section's title, and under it.
  static let headingAbove = Platform.pick(mac: Spacing.s, mobile: Spacing.m)
  static let headingUnder = Spacing.xxs
  /// The most the rows stand on a wide room: about Rex's fifteen.
  static let most: CGFloat = Platform.pick(mac: 420, mobile: 440)
  /// The least the rows keep, one row's height.
  static let least: CGFloat = row
  /// The room for the line saying nothing matches.
  static let noMatch: CGFloat = Platform.pick(mac: 72, mobile: 96)
  /// The hints' line at the foot.
  static let footer: CGFloat = Platform.pick(mac: 30, mobile: 36)
  /// Between the hints at the foot.
  static let hintGap = Platform.pick(mac: Spacing.m, mobile: Spacing.l)
  /// The largest text size a symbol, the field's clear button and the close button grow to, the last before the
  /// accessibility sizes: past it the names and what is typed take the room.
  static let largestSymbolType = DynamicTypeSize.xxxLarge
  /// How small the panel is as it comes, from its top: a touch, so it reads as settling where it hangs.
  static let scale: CGFloat = 0.98

  /// Whether a room is narrow, as a phone's or an iPad's narrow window.
  ///
  /// - Parameter width: The room's width.
  /// - Returns: Whether the panel takes the room's width.
  static func compact(_ width: CGFloat) -> Bool {
    width < compactUnder
  }

  /// Where the panel stands in a room and how tall its rows may stand: on a narrow room under its top, as wide as it
  /// less ``edge`` each side, its rows down to the room's foot, a keyboard's top; on a wide one ``topShare`` down,
  /// ``width`` wide, its rows up to ``most``; never wider than the room, and its rows never under ``least``. Where it
  /// hangs is the room's own, whatever a keyboard covers, so a keyboard coming up as it opens moves only its foot.
  ///
  /// - Parameters:
  ///   - room: The room's size, clear of the bars.
  ///   - keyboard: How far up the room's foot a keyboard covers.
  ///   - width: The panel's width on a wide room, as the text size scales it.
  ///   - chrome: The panel's height but its rows: its field and its foot.
  /// - Returns: The gap above the panel, its width, and its rows' most.
  static func panel(
    room: CGSize,
    keyboard: CGFloat = .zero,
    width: CGFloat,
    chrome: CGFloat
  ) -> (top: CGFloat, width: CGFloat, rows: CGFloat) {
    let narrow = compact(room.width)
    let share = room.height * topShare
    let top = narrow ? edge : share.rounded()
    let across = max(narrow ? room.width - edge * 2 : min(width, room.width - edge * 2), .zero)
    let down = room.height - keyboard - top - chrome - edge
    return (top, across, max(narrow ? down : min(down, most), least))
  }
}
