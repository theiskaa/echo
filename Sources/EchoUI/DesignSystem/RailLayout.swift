import SwiftUI

/// The two rails a visit's picture stands between where the page gives the picture more room that way
/// (``StageStand``): the keys row's keys down one, the bar's controls and the keys' tools down the other, a key across
/// each.
enum RailLayout {
  /// Between a rail and the picture's room.
  static let gap = WindowChrome.cardInset
  /// A rail's top and foot from the page's.
  static let inset = Spacing.s
  /// Between a rail's parts, top to bottom.
  static let spacing = Spacing.s
  /// About how far down the system's bar reaches over a visit's page, the status bar over it included, which the
  /// picture's room starts under where the bar shows: what the rule weighs the rails against.
  static let barReach: CGFloat = 78
  /// How much more of the picture the rails must give for them to stand: at least this many times the area.
  static let gain: CGFloat = 1.15
  /// The shape of Mac the rule weighs the two by, a MacBook's 16:10, so the choice never changes with the display
  /// shown.
  static let usualDisplay = CGSize(width: 16, height: 10)
  /// How much of the picture's room the panel of the Mac's commands beside the keys' rail spans.
  static let panelShare: CGFloat = 0.7
  /// The largest text size the rails take outside their keys, the ways out, Watch and Control, the menu and Take
  /// Control, as the system's bar takes no larger: past it the glyphs outgrow their round buttons. A long press shows
  /// each large instead.
  static let largestText = DynamicTypeSize.xxxLarge

  /// How long nothing on the rails, or at full screen's sides, is used before they rest (``RailRest``) or go. Settings
  /// and Gestures say it in words, which change with it. Not measured.
  static let restsAfter = Duration.seconds(4)
  /// The rails' ink while they rest: out of the picture's way, and clearly more than a key that is off
  /// (``ControlLayout/disabled``), as every key on them still works at the first touch.
  static let restingInk = 0.65

  /// The least the tip about the keys takes across, so its words don't stand one to a line: as a card on the picture.
  static let tipLeast = CornerCardLayout.leastWidth

  /// Whether the rails may rest: only with keys on them that send, and not while a finger holds one, a modifier is
  /// down, the person talks to type, or the panel of the Mac's commands, the card of its windows, the list of every key
  /// or a tip is up.
  ///
  /// - Parameters:
  ///   - keys: The keys on them; nil while there are none, as while the person watches or types.
  ///   - held: Whether a finger holds one.
  /// - Returns: Whether they may.
  static func mayRest(keys: KeyRowState?, held: Bool) -> Bool {
    guard let keys, keys.isEnabled, !held else {
      return false
    }
    return keys.isAtRest
  }

  /// How wide the tip about the keys is beside their card: half the panel of the Mac's commands at the text's usual
  /// size, and up to the whole of it in larger text, whose words take room as the square of their size where the
  /// picture grows no taller, so on a small iPhone it stands under a files card at the picture's top, its ✕ in reach
  /// at any text size. Never wider than a note's card spreads, which would then stand away from the keys, nor, where
  /// the panel is, narrower than ``tipLeast``, as beside an upright phone's picture in full screen.
  ///
  /// - Parameters:
  ///   - panel: How wide the panel is.
  ///   - key: A key's height, as scaled.
  /// - Returns: The width.
  static func tipWidth(panel: CGFloat, key: CGFloat) -> CGFloat {
    let grown = key / KeyRowLayout.key
    return min(panel, NoteCardLayout.width, max(tipLeast, panel / 2 * grown * max(1, grown)))
  }

  /// How far over the foot of the keys' card the tip about them ends, beside the card over the picture's near side:
  /// clear of the files card's place at the picture's foot, whether or not one shows, so a tip about pasting a file
  /// never covers how far it is, nor moves for it; none where the card itself ends over that place, or the files card's
  /// place is at the picture's top.
  ///
  /// - Parameters:
  ///   - card: How far down the rails' room the keys' card ends.
  ///   - files: How far down it the files card's place at the picture's foot begins
  ///     (``StageStand/filesTop(display:rests:key:)``); nil while that place is at the picture's top.
  /// - Returns: The distance.
  static func tipRaise(card: CGFloat, files: CGFloat?) -> CGFloat {
    files.map { max(.zero, card - $0) } ?? .zero
  }

  /// Whether the display's button stands on the tools' rail, between the menu and Watch · Control: only where the keys'
  /// tools under it keep lines a finger finds, no shorter than a key's cell narrows to
  /// (``KeyRowLayout/cellLeast``), as they don't on a zoomed phone; else the displays are in
  /// the menu.
  ///
  /// - Parameters:
  ///   - height: How tall the rail is.
  ///   - width: How wide it is.
  ///   - tools: How many tools stand under them.
  /// - Returns: Whether it does.
  static func holdsDisplay(height: CGFloat, width: CGFloat, tools: Int) -> Bool {
    let room = toolsRoom(height: height, width: width, buttons: 3)
    let line = KeyRowFit.tools(height: room, key: width - KeyRowLayout.padding * 2, lines: tools)
    return line >= KeyRowLayout.cellLeast
  }

  /// The room the tools' rail leaves its tools under the capsule at its top.
  ///
  /// - Parameters:
  ///   - height: How tall the rail is.
  ///   - width: How wide it is, as the capsule's round ends are.
  ///   - buttons: How many buttons the capsule holds.
  /// - Returns: The room.
  static func toolsRoom(height: CGFloat, width: CGFloat, buttons: Int) -> CGFloat {
    max(height - ViewerLayout.barButton * CGFloat(buttons - 1) - width - spacing, .zero)
  }

  /// A rail's width at the person's text size: a key's cell and its card's padding. Two of them and their gaps take
  /// 112 pt of a page at the default text size, 4 pt more than the one rail of two columns they took the place of, so
  /// on a phone 874 pt wide a MacBook's picture, which the page's height bounds there, stands as large between them as
  /// it did beside it.
  ///
  /// - Parameter key: A key's height, as scaled.
  /// - Returns: Its width.
  static func width(key: CGFloat) -> CGFloat {
    KeyRowFit.key(key) + KeyRowLayout.padding * 2
  }
}
