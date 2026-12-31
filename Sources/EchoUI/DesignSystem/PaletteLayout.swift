import SwiftUI

/// The command palette's sizes: an opaque panel hung near the room's top, on a phone just under the status bar and as
/// wide as the screen less a margin, or on its side by the screen's edge; its search field inside it, as tall as a row;
/// rows of a symbol and words at a list's density. On a Mac: 13 pt words in 28 pt rows, with a symbol's column.
enum PaletteLayout {
  /// The panel's width where the room is wide: on a Mac, 330 pt with the symbols' column and its gap; on a phone or an
  /// iPad, that grown from 13 pt words to the body's.
  static let width: CGFloat = Platform.pick(mac: 400, mobile: 460)
  /// Under this room width the panel takes the room's width less ``edge`` each side, stands at its top, and has a
  /// round close button beside its field, as on a phone or an iPad's narrow window; never on a Mac, whose window is
  /// never narrower than its least.
  static let compactUnder: CGFloat = Platform.pick(mac: MainLayout.leastSize.width, mobile: 520)
  /// Under this room height the panel's text stops growing, as on a phone on its side, whose on-screen keyboard leaves
  /// it about 190 pt; never on a Mac.
  static let lowUnder: CGFloat = Platform.pick(mac: .zero, mobile: 480)
  /// Between the panel and the room's sides on a narrow room, its top on a low one, and its foot everywhere.
  static let edge = Spacing.s
  /// How far over a narrow room's top the panel starts, so it hides all of a page's bar: the glass of the bar's buttons
  /// has a rim a pixel over that top.
  static let overBar = Spacing.xxs
  /// How far down a wide room the panel hangs, as a share of the room's height: about an eighth down, or less in a room
  /// too low for ``overKeyboard`` between it and an on-screen keyboard.
  static let topShare: CGFloat = 1.0 / 8.0
  /// The least a wide room's panel hangs down, unless the room is ``crowded(_:)``: under a page's bar, whose foot is
  /// 54 pt down the room on an iPad (measured on iOS 27.2); on a Mac, whose room holds no bar, ``edge``.
  static let underBar: CGFloat = Platform.pick(mac: edge, mobile: 54)
  /// How far up a wide room's foot an on-screen keyboard reaches where it takes the most of it: 402 pt of 768 on an
  /// 11-inch iPad on its side (measured on iOS 27.2); none on a Mac.
  static let keyboardMost: CGFloat = Platform.pick(mac: .zero, mobile: 402)
  /// What the panel shows over that keyboard at the default text size: its field, and four rows under two titles, each
  /// about 30 pt with the gaps around it.
  static let overKeyboard = row + inset * 2 + row * 4 + 30 * 2
  /// Inside the panel, around its field and its rows, so the field and the highlight stand concentric with it.
  static let inset = Spacing.s
  /// The field's height and a row's least, so the field is no larger than what it finds.
  static let row: CGFloat = Platform.pick(mac: 28, mobile: 40)
  /// The panel's corners on a wide room, and on a narrow one, where its field, the round close button and the lit row
  /// are capsules: a row's half height and the inset, so all three stand concentric with the panel.
  static let radius: CGFloat = 20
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
  /// The most the rows stand on a wide room: about fifteen.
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

  /// Whether the field says only the short words: at the accessibility text sizes on a narrow room, where the system
  /// shrinks the long ones, a Mac's name in them, to a few points before it cuts them.
  ///
  /// - Parameters:
  ///   - width: The room's width.
  ///   - size: The text's size.
  /// - Returns: Whether it does.
  static func shortens(_ width: CGFloat, at size: DynamicTypeSize) -> Bool {
    compact(width) && size.isAccessibilitySize
  }

  /// Whether a wide room is so low that ``keyboardMost`` would leave the panel under a page's bar fewer than three
  /// rows, as on any phone on its side: it hangs at the room's top there, whatever a keyboard covers. Where an
  /// on-screen keyboard comes with it, its groups go unnamed there too, so what is left shows a row more.
  ///
  /// - Parameter room: The room's size, whatever a keyboard covers.
  /// - Returns: Whether it is.
  static func crowded(_ room: CGSize) -> Bool {
    let rows = room.height - keyboardMost - underBar - edge - (row + inset * 2)
    return !compact(room.width) && rows < row * 3
  }

  /// The largest text the panel shows: on a low room, and on a wide one ``keyboardMost`` can leave as low, the last
  /// before the accessibility sizes, as past it the field alone would take what an on-screen keyboard leaves the panel,
  /// and no command would show under it.
  ///
  /// - Parameter room: The room's size, whatever a keyboard covers.
  /// - Returns: The size.
  static func largestText(in room: CGSize) -> DynamicTypeSize {
    let clear = compact(room.width) ? room.height : room.height - keyboardMost
    return clear < lowUnder ? .xxxLarge : .accessibility5
  }

  /// Where the panel stands in a room and how tall it and its rows may stand: on a narrow room from ``overBar`` over
  /// its top, as wide as it less ``edge`` each side, down to the room's foot, a keyboard's top; on a wide one
  /// ``topShare`` down, or higher where a keyboard would leave it less than ``overKeyboard``, as far as ``underBar``,
  /// or as ``edge`` under the top of a crowded one, ``width`` wide, its rows up to ``most``; never wider than the room,
  /// and its rows never under ``least``. Where it hangs is the room's own, whatever a keyboard covers, so a keyboard
  /// coming up as it opens moves only its foot.
  ///
  /// - Parameters:
  ///   - room: The room's size, clear of the bars.
  ///   - keyboard: How far up the room's foot a keyboard covers.
  ///   - width: The panel's width on a wide room, as the text size scales it.
  ///   - start: Where the half of the room it stands in starts, past a fold down through it; zero for all the room.
  ///   - fold: Where a fold across the room starts, which the panel ends over; nil with none.
  /// - Returns: The gap above the panel, its width, its height's most, and its rows' most.
  static func panel(
    room: CGSize,
    keyboard: CGFloat = .zero,
    width: CGFloat,
    past start: CGFloat = .zero,
    over fold: CGFloat? = nil
  ) -> (top: CGFloat, width: CGFloat, height: CGFloat, rows: CGFloat) {
    let narrow = compact(room.width)
    let share = room.height * topShare
    let clear = room.height - keyboardMost - overKeyboard - edge
    let highest = crowded(room) ? edge : underBar
    let top = narrow ? -overBar : max(highest, min(share.rounded(), clear))
    let across = max(narrow ? room.width - edge * 2 : min(width, room.width - start - edge * 2), .zero)
    let foot = min(room.height - keyboard, fold ?? .infinity)
    let down = max(foot - top - edge, .zero)
    return (top, across, down, max(narrow ? down : min(down, most), least))
  }
}
