import SwiftUI

/// The keys row's sizes. Only iOS draws the row, so each is iOS's alone, chosen to be right at a phone's width too.
public enum KeyRowLayout {
  /// A key's height at the default text size: the touch minimum. Its cell across is narrower (``cell``).
  static let key: CGFloat = 44
  /// A key's cell across at the default text size: every key's the same, words and symbols alike, the joystick too, but
  /// on a middle's page with room to spare (``spreadMost``). The standard row takes thirteen cells: Actions and the
  /// microphone, its middle's room for the eight shortcut keys with More at its end, then the arrows and the Keyboard
  /// key, the two cards' keys with ``toolExtra`` each, 508 pt across; where the room is less the cells narrow to
  /// ``cellLeast``, so it fits whole from 434 pt. Cells touch, so the whole cell takes the finger; the room between
  /// keys is the cell's own, round its ``highlight``.
  static let cell: CGFloat = 36
  /// The least a key's cell narrows across, at the default text size, for one key more to show whole: as wide as a
  /// key on the system's own keyboard, 1.5 pt between the circles. Six keys, every modifier among them, More and the
  /// two tools fit so beside Actions and the microphone from 371 pt across, under the 374 pt a 390 pt iPhone gives the
  /// row.
  static let cellLeast: CGFloat = 31.5
  /// How small a key's face gets under the finger, of its size: seen at a glance past the finger's edge, and still
  /// read.
  static let pressedScale: CGFloat = 0.82
  /// How many times its width a key's cell spreads at most, where the middle's page has fewer keys than it has
  /// room for: 54 pt apart, so a few keys still read as one group.
  static let spreadMost: CGFloat = 1.5
  /// How much wider a cell of the two side cards is than a key's, at the default text size: the arrows and the Keyboard
  /// key are the row's most pressed, so their card stands a little apart from the keys beside it, and the left card
  /// is as wide, so the row stands even.
  static let toolExtra: CGFloat = 4
  /// How much of the Keyboard key's side the arrows beside it take of a finger, past their own cell (``KeyRowReach``).
  /// Unmeasured.
  static let arrowsShare: CGFloat = 4
  /// How far past the row's end the Keyboard key takes a finger, on a row that ends at the window's margin: the margin.
  static let edgeReach = Spacing.s
  /// The round highlight under a key's face, pressed, held once, locked or held, the joystick's while a finger holds
  /// it, across: a true circle inside its cell, 6 pt clear of its neighbour's, and 1.5 at
  /// ``cellLeast``.
  static let highlight: CGFloat = 30
  /// The most a key grows with the person's text, at the largest sizes: half again the minimum, so a phone's row still
  /// holds More, Esc and the modifiers.
  static let keyMost: CGFloat = 64
  /// What a key's size grows with: the text style of its glyphs.
  static let keyGrowth = Font.TextStyle.title3
  /// The largest text size the row's words and glyphs take: past it a key has stopped growing, and they would not fit.
  static let largestText = DynamicTypeSize.accessibility1
  /// Inside the row's glass, around its cells.
  static let padding: CGFloat = 2
  /// How far in from a key's highlight its word sets, so no word is wider than the key's circle.
  static let wordInset: CGFloat = 2
  /// The least a key's word shrinks to, of its size, so no word is ever cut. Not measured since a long shortcut stands
  /// on two lines: it is what one needed on a line, a third of its size.
  static let wordLeastScale: CGFloat = 0.3
  /// The sizes of a long shortcut's two lines, its modifiers and its key, of a word's: as large as leaves four
  /// modifiers whole in the key's circle, and the two lines in its height.
  static let stackedModifiers: CGFloat = 0.6
  static let stackedKey: CGFloat = 0.8
  /// How far a tile's fill on the panel of the Mac's commands stands in from its cell all round, so the panel's glass
  /// shows round it; the cell the finger touches keeps its whole size.
  static let fillInset: CGFloat = 4
  /// A tile's corner: on the panel of the Mac's commands, and a key's in Customize Keys and in a shortcut's form.
  static let tileCorner: CGFloat = 12
  /// The bar under a locked modifier's glyph, as a Caps Lock key's light: its width and height.
  static let lockBar = CGSize(width: 12, height: 2)
  /// Between a locked modifier's glyph and its bar, which stand centred in the fill as one.
  static let lockBarGap: CGFloat = 2
  /// A face's size on a key at the default text size, symbol or word, as its text style grows it: one size and one
  /// weight for every key but the arrows and the tall symbols (``glyphScale(_:)``).
  static let glyphSize: CGFloat = 22
  /// How large a symbol is drawn, of a face's size: a clipboard and two pages stand 26 and 27 pt tall at 22 pt where
  /// the symbols beside them stand 17 to 23, so the two are drawn smaller, 22 and 23 pt tall.
  ///
  /// - Parameter symbol: The symbol's name.
  /// - Returns: Its share of the size.
  static func glyphScale(_ symbol: String) -> CGFloat {
    [KeyRowSymbols.paste, KeyRowSymbols.command(.copy)].contains(symbol) ? 0.85 : 1
  }
  /// How far up a symbol is drawn, of its size, so its ink stands on the row's middle: a clipboard's stands
  /// half a point under it as large as it is drawn, the others' within 0.2.
  ///
  /// - Parameter symbol: The symbol's name.
  /// - Returns: Its share of the size.
  static func glyphRise(_ symbol: String) -> CGFloat {
    symbol == KeyRowSymbols.paste ? 0.036 : .zero
  }
  /// The box every symbol stands centred in, so their optical middles line up whatever their shapes.
  static let glyphBox: CGFloat = 28
  /// A word's size on a key at the default text size, on the symbols' middle line.
  static let wordSize: CGFloat = 19
  /// The dot on More while the shortcut keys stand in the middle and a modifier of the person's keys out of sight is
  /// held or locked.
  static let moreDot: CGFloat = 6
  /// How far in from More's top trailing corner the dot sits.
  static let moreDotInset: CGFloat = 8
  /// Between the row and what stands above it, and between a pressed key and its callout.
  static let lift: CGFloat = 6
  /// Around the words of a pressed key's callout.
  static let calloutPadding = EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
  /// A callout's corner: a capsule's at a cell's height.
  static let calloutCorner = key / 2
  /// Where across the row a callout stands centred over its key, as shares of the row's width: nearer an
  /// end, it lines up with the key's outer side, so it stays on the screen.
  static let popupCentred: ClosedRange<CGFloat> = 0.25...0.75
  /// The panel of the Mac's commands' corners: a tile's, round its padding.
  static let panelCorner = tileCorner + padding
  /// The least a cell of the panel of the Mac's commands takes across, of a key's height: room for a name, as
  /// "Close Window", so a phone's panel holds four across.
  static let panelCellLeast: CGFloat = 2
  /// The most a cell of the panel of the Mac's commands takes across, of a key's height, where the row is wide.
  static let panelCellMost: CGFloat = 2.25
  /// The most one takes where the panel's cells share all of the row, as wide as the card of the Mac's windows: 2.6 on
  /// a folded Duo and 2.8 on an iPhone SE at the largest text.
  static let panelCellShared: CGFloat = 3
  /// The arrows' dial over their joystick while a finger holds it, of the key's size: 64 pt at the default text size,
  /// half again the key, so it shows which arrow goes and covers little of what is above the row.
  static let dialScale: CGFloat = 1.45
  /// Between the joystick's key and the dial over it: near enough to read as the key's own, and clear of the thumb,
  /// whose tip reaches about 12 pt above where it touches while the key's top is 22 pt above its middle.
  static let dialLift: CGFloat = 10
  /// The least the dial shrinks to where the room above its key is short, of the key's size.
  static let dialLeastScale: CGFloat = 1.2
  /// The least room left between the dial and the top and the ends of the row's room.
  static let dialMargin = Spacing.s
  /// How far a finger slides on the arrows for the knob to reach the rim, where any way it points is taken, near a
  /// diagonal too, and past which the stick's middle trails it (``JoystickPull``): twice the slide that presses an
  /// arrow. Unmeasured.
  public static let stickReach: CGFloat = 24
  /// The least room left between the panel of the Mac's commands and the top of the row's room.
  static let panelMargin = Spacing.s
  /// The room the arrows' dial stays inside: the picture's room, under the window's bar, which would cover the dial. A
  /// row in no such room keeps to the window.
  public static var room: NamedCoordinateSpace {
    .named("KeyRowLayout.room")
  }
  /// Each bar across the arrow that makes ⇞ and ⇟, of the up arrow symbol's frame: as wide as half its head, and as
  /// thick as its shaft, 1.7 pt in a frame 22 pt tall at 20 pt.
  static let pageBar = CGSize(width: 0.42, height: 0.077)
  /// Where the two bars cross the up arrow's shaft, down its symbol's frame: below the arrowhead, which ends at 0.45.
  static let pageBars: ClosedRange<CGFloat> = 0.6...0.76
  /// Between the row's three cards: the left key's, the keys', and the tools'.
  static let cardGap: CGFloat = 6
  /// How near the row's glass comes to another pane in its container before the two flow together: under the gap
  /// between its cards, so at rest each card stands alone, while the watching bar's glass parting into the cards flows
  /// as one.
  static let glassReach: CGFloat = 4
  /// How much of the page's colour lies on the glass on the picture (``FullScreenGround``). Measured on an iPhone 17
  /// Pro's simulator over a page of small words, a key stands out 9.4 to 1 in the dark over a white page, and 14.6 in
  /// the light over a black one; with 0.65 of it under the glass, 3.7 and 12.4.
  static let pictureGround = 0.7
  /// The same with Increase Contrast.
  static let pictureGroundStrong = 0.92
  /// The most the fade at a scrolling card's edge covers, on the part of a key cut there.
  static let fade: CGFloat = 22
  /// How far the shade at an edge that more keys wait past reaches in from it: what is left between a key's sign and
  /// its cell's side on a phone. Set by eye.
  static let waitingShade: CGFloat = 7
  /// How long a touch on a key stays before it is a hold: in a middle that scrolls, a modifier or a key that repeats
  /// goes down then, and any other key waits for its lift (``KeyRowTouch``). On the picture, a touch held this long is
  /// a hold too, and two taps on a modifier this close together lock it.
  public static let hold = Duration.milliseconds(400)
  /// How long after the person takes control a tap may be the second of a quick two on Take Control: the keys that come
  /// in the button's place take no touch then, and where the trackpad may have that place, a tap on it clicks nothing.
  /// And how long after the trackpad's lesson is done or skipped a finger landing there presses nothing. As long as the
  /// strip of typed text gives a line that came back. A starting value, not measured.
  public static let settle = Duration.milliseconds(500)
  /// How far past its edges a key that takes its press back keeps a finger: as far as the system's own buttons do,
  /// which the keys in a middle that scrolls are, measured on iOS 26.5 and 27.0.
  static let slack: CGFloat = 70
  /// How far past its edges the Keyboard key keeps a finger, whose lift brings the keyboard up: far less, so one that
  /// slides to the arrows beside it brings up none, and one that rolls as it lifts still does. Unmeasured.
  static let nearSlack: CGFloat = 12
  /// The row's own room, where ⌘'s finger and the panel of the Mac's commands are both told, so the command under the
  /// finger can be found.
  public static var rowSpace: NamedCoordinateSpace {
    .named("KeyRowLayout.rowSpace")
  }
  /// The most cells across a line of the panel of the Mac's commands, on a phone and on a wide row alike: the eight
  /// that edit fill two lines, and the panel stays a panel over the pad, never a strip.
  static let panelColumnsMost = 4
  /// A line of the panel of the Mac's commands, down, of a key's height: a symbol over a name over its keys.
  static let panelLine: CGFloat = 1.6
  /// How much of a line's height the fade covers where more lines lie past the panel's edge: into the names, so a line
  /// that ends right at the edge shows it too. Set by eye.
  static let panelFade = 0.7
  /// The room a rule between two groups on the panel takes, the rule in its middle.
  static let panelRule: CGFloat = 14
  /// How far a rule, and the line at the panel's foot, stand in from the panel's sides, as its title does.
  static let panelInset: CGFloat = 14
  /// How strong a command's keys stand on the panel, in its name's own ink: about 5.5 to 1 on the panel, where the
  /// system's second ink came to 3 to 1 on its glass.
  static let panelKeys = 0.62
  /// The least cells across a panel with a line of its own at its foot, which holds a name and its keys side by side,
  /// or as many as fit where that is fewer.
  static let panelLastCells = 3
  /// A key's tile in Customize Keys: a key's own size.
  static let editorTile = key
  /// Between two keys' tiles in Customize Keys, side by side or on two lines.
  static let editorGap = Spacing.s
  /// How far a key's place in a part reaches past its tile in Customize Keys, all round: half the gap, so the places
  /// of two keys side by side meet and a key let go between them lands on one.
  static let editorReach = editorGap / 2
  /// How far off the screen's pixels a key stands in Customize Keys, far too little to see. iOS 27 begins to fade the
  /// shadow of a key let go half way to its place, which it rounds to whole pixels: let go right where it was lifted
  /// from, with no way to go, a key kept its shadow to the end and lost it in one frame.
  static let editorNudge: CGFloat = 0.001
  /// The ring round a tile or an empty place in Customize Keys while a dragged key is over it.
  static let editorRing: CGFloat = 2
  /// The least a key's menu takes across in Customize Keys, and a choice in it down: the system's own menu's 250 pt,
  /// and a finger's room, 2 pt more than that menu gives.
  static let editorMenu = CGSize(width: 250, height: 44)
  /// Round the choices in that menu, and how far their words stand in from there, as in the system's.
  static let editorMenuEdge = Spacing.s
  static let editorMenuInset: CGFloat = 20
  /// How tall a key stands in a shortcut's form, at the standard text size: a finger's room, as the modifiers are
  /// tapped on and off.
  static let shortcutTile: CGFloat = 52
  /// The dashes of an empty place's outline in Customize Keys, and the gaps between them.
  static let editorDash: [CGFloat] = [4, 3]
  /// How wide a part's name stands before its keys in Customize Keys, at the standard text size: "Favorites" whole,
  /// and four keys beside it on an iPhone.
  static let editorLabel: CGFloat = 84
  /// The least a key to add takes across in Customize Keys at the standard text size, its name under its tile, so
  /// "Notification" stands whole: four across on an iPhone, three on an iPhone SE.
  static let editorAddCell: CGFloat = 76
  /// The corners of the card of notes and sends over the typing row.
  static let stripCorner: CGFloat = 16
  /// Inside the card of notes and sends that may not have reached the Mac over the typing row, round its words and
  /// buttons.
  static let stripPadding = EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 6)
  /// A key's face in Line, of its ink, where the key acts on the Mac and not on the line: quiet, as a key that is off
  /// reads, so the row says the mode too. On the Mac's picture it keeps more: measured as ``pictureGround``, it stands
  /// out 5.0 to 1 at least.
  ///
  /// - Parameter onPicture: Whether it lies on the Mac's picture (``FullScreenGround``).
  /// - Returns: The opacity.
  static func quiet(onPicture: Bool) -> Double {
    onPicture ? 0.6 : ControlLayout.disabled
  }
}
