import SwiftUI

/// The keys row's sizes. Only iOS draws the row, so each is iOS's alone, chosen to be right at a phone's width too.
public enum KeyRowLayout {
  /// A key's cell at the default text size, across and down: the touch minimum. Where the keys don't all fit, a cell
  /// narrows across to ``packedKey`` of it and keeps this height. Cells touch, with no gap between them, as the keys of
  /// the system's own keyboard bar do, so the whole cell takes the finger.
  static let key: CGFloat = 44
  /// The most a key grows with the person's text, at the largest sizes: half again the minimum, so a phone's row still
  /// holds More, Esc and the modifiers.
  static let keyMost: CGFloat = 64
  /// What a key's size grows with: the text style of its glyphs.
  static let keyGrowth = Font.TextStyle.title3
  /// The largest text size the row's words and glyphs take: past it a key has stopped growing, and they would not fit.
  static let largestText = DynamicTypeSize.accessibility1
  /// Inside the row's glass, around its cells.
  static let padding: CGFloat = 2
  /// The line between two groups of keys, as between Esc and Tab and the modifiers: on their shared edge, taking no
  /// room.
  static let hairline: CGFloat = 1
  /// How tall the line between two groups stands, of a cell's height.
  static let hairlineShare: CGFloat = 0.5
  /// How far in from a key's sides its word sets, on one line: just inside its fill.
  static let wordInset: CGFloat = fillInset + 1
  /// The least a key's word shrinks to, of its size, so no word is ever cut: the person's longest shortcut, four
  /// modifiers and a key such as F12, needs a third of its size on a packed key.
  static let wordLeastScale: CGFloat = 0.3
  /// The ring round a modifier held for the next key, in the accent, so once differs from locked in kind as well as
  /// in hue.
  static let onceRing: CGFloat = 2
  /// How far a key's fill, pressed, held once, locked or held, stands in from its cell all round, so a line of the
  /// row's glass shows round it, also at the row's round ends; the cell the finger touches keeps its whole size.
  static let fillInset: CGFloat = 4
  /// The bar under a locked modifier's glyph, as a Caps Lock key's light: its width and height.
  static let lockBar = CGSize(width: 12, height: 2)
  /// Between a locked modifier's glyph and its bar, which stand centred in the fill as one.
  static let lockBarGap: CGFloat = 3
  /// A glyph's size on a key at the default text size, as its text style sets it, which the key reads its ink at.
  static let glyphSize: CGFloat = 20
  /// A word's size on a key at the default text size, as its text style sets it.
  static let wordSize: CGFloat = 13
  /// The dot on More while a modifier in its tray is held or locked.
  static let moreDot: CGFloat = 6
  /// How far in from More's top trailing corner the dot sits.
  static let moreDotInset: CGFloat = 7
  /// Between the row and More's tray above it, and between a pressed key and its callout.
  static let lift: CGFloat = 6
  /// Around the words of a pressed key's callout.
  static let calloutPadding = EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
  /// A callout's corner: a capsule's at a cell's height.
  static let calloutCorner = key / 2
  /// Where across the row a callout or the dial stands centred over its key, as shares of the row's width: nearer an
  /// end, it lines up with the key's outer side, so it stays on the screen.
  static let popupCentred: ClosedRange<CGFloat> = 0.25...0.75
  /// More's tray's corners: a callout's, round its padding.
  static let trayCorner = calloutCorner + padding
  /// How big More's tray is as it starts to open, and as it has closed, of its size.
  static let trayScale: CGFloat = 0.92
  /// The arrows' dial over their joystick while a finger holds it, of the key's size: 132 pt at the default text size,
  /// wider than a thumb's tip, so its arrowheads are as large as a glyph on the row and the dot's lean shows past the
  /// thumb's edge.
  static let dialScale: CGFloat = 3
  /// Between the joystick's key and the dial over it: a thumb's tip reaches about 12 pt above where it touches, half a
  /// key past the key's top, so the dial stands clear of it, where a callout over a key tapped needs only ``lift``.
  static let dialLift: CGFloat = 16
  /// The least the dial shrinks to where the room above its key is short, of the key's size: 88 pt at the default text
  /// size, still twice the key, so its arrowheads stay as large as the key's glyphs.
  static let dialLeastScale: CGFloat = 2
  /// The least room left between the dial and the top of the row's room.
  static let dialMargin = Spacing.s
  /// The room the arrows' dial stays inside: the picture's room, under the window's bar, which would cover the dial. A
  /// row in no such room keeps to the window.
  public static var room: NamedCoordinateSpace {
    .named("KeyRowLayout.room")
  }
  /// The row's other keys while a finger holds the joystick, of their ink: dim enough that the joystick and its dial
  /// lead, light enough that the row still reads as there.
  static let dimmedWhileHeld = 0.35
  /// Each bar across the arrow that makes ⇞ and ⇟, of the up arrow symbol's frame: as wide as half its head, and as
  /// thick as its shaft, 1.7 pt in a frame 22 pt tall at 20 pt.
  static let pageBar = CGSize(width: 0.42, height: 0.077)
  /// Where the two bars cross the up arrow's shaft, down its symbol's frame: below the arrowhead, which ends at 0.45.
  static let pageBars: ClosedRange<CGFloat> = 0.6...0.76
  /// Between the row's cards where its keys don't fit on one, the picture showing between them: narrow, so the room
  /// goes to the keys.
  static let cardGap: CGFloat = 6
  /// The least a key's cell takes across where the keys don't all fit at a key's width and pack closer, of a key's
  /// width: a three-letter word such as "esc" or "tab" fits on it at its full size at every text size, and a longer
  /// one, such as "space" or a shortcut, shrinks to fit (``wordLeastScale``). The cell keeps a key's height, and cells
  /// still touch, so a finger has the whole of it.
  static let packedKey: CGFloat = 0.75
  /// The most the fade at a scrolling card's edge covers, on the part of a key cut there.
  static let fade: CGFloat = 24
  /// The least of a key a scrolling card shows cut at its edge, of a key's width: enough of its glyph to see a key
  /// waits there, never so much it reads as whole. The glyphs are 13 to 16 pt wide in a 44 pt cell.
  static let cutLeast: CGFloat = 0.4
  /// The most of a key a scrolling card shows cut at its edge, of a key's width.
  static let cutMost: CGFloat = 0.5
  /// How long a touch on a key stays before it is a hold: in a middle that scrolls, a modifier or a key that repeats
  /// goes down then, and any other key waits for its lift (``KeyRowTouch``). On the picture, a touch held this long is
  /// a hold too, and two taps on a modifier this close together lock it.
  public static let hold = Duration.milliseconds(400)
  /// A key's face beside its name in Customize Keys.
  static let mark: CGFloat = 36
  /// The widest the paste tip over the row's end grows, so its words wrap to lines easy to read.
  static let tipWidth: CGFloat = 420
  /// The paste tip's corners.
  static let tipCorner: CGFloat = 16
  /// Above and below the paste tip's words.
  static let tipPadding: CGFloat = 8
  /// Inside the strip of typed text, round its words and buttons.
  static let stripPadding = EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 6)
}
