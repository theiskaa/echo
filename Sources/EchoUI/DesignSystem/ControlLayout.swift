import SwiftUI

/// The shared components' sizes: tiles, rows, buttons, dots, chips and key caps.
/// On iOS a size with two values is a finger's, and a height is the least a control takes.
enum ControlLayout {
  /// Whether what holds words grows with them, as text follows the person's text size: on iOS, where a button's or a
  /// row's height is the least it takes and a help line takes every line it needs. On the Mac text keeps its size, and
  /// each keeps its height.
  static let growsWithText = Platform.pick(mac: false, mobile: true)

  /// Whether a row's control may go under its words. At an accessibility size a name and a control beside it often
  /// don't both fit, and the name would break inside a word, so there the control goes under the name where the two
  /// don't fit whole on one line, and a control wider than the row shrinks to it. At other sizes, and on the Mac,
  /// where text keeps its size, the control stays beside at its own width, and a long name wraps between its words.
  /// A control as wide as its words may go under at every size text grows to: a menu shows its choice, often longer
  /// than the row's name, and from one step over the standard size the name beside it breaks inside a word, and three
  /// steps over is gone; a value can be a sentence.
  ///
  /// - Parameters:
  ///   - textSize: The person's text size.
  ///   - wide: Whether the control is as wide as its words: a menu that shows its choice, or a value.
  /// - Returns: Whether it may.
  static func controlMayGoUnder(at textSize: DynamicTypeSize, wide: Bool = false) -> Bool {
    growsWithText && (wide || textSize.isAccessibilitySize)
  }

  /// The largest text size a row's chevron grows to.
  static let chevronLargestText = DynamicTypeSize.accessibility1

  static let tile: CGFloat = Platform.pick(mac: 28, mobile: 36)
  /// A Mac's row, as the panel and the sidebar both draw it: its height, its inset, the gap after its tile, and the
  /// symbol in the tile.
  static let macRow: CGFloat = Platform.pick(mac: 44, mobile: 56)
  static let macRowInset: CGFloat = Platform.pick(mac: 10, mobile: 12)
  static let macRowGap: CGFloat = Platform.pick(mac: 10, mobile: 12)
  static let macRowIcon: CGFloat = Platform.pick(mac: 15, mobile: 18)
  static let tileIcon: CGFloat = Platform.pick(mac: 15, mobile: 18)
  static let formTileIcon: CGFloat = Platform.pick(mac: 16, mobile: 18)
  /// A row's symbol on no tile, beside the row's words.
  static let rowSymbol: CGFloat = Platform.pick(mac: 13, mobile: 17)
  /// A warning row's symbol, drawn 16 pt wide.
  static let warningSymbol: CGFloat = 13
  static let hairline: CGFloat = 0.5
  /// How far iOS draws a switch past its own frame, measured on iOS 27.2: a row's switch stands as far in, so it ends
  /// where the values and chevrons of the rows around it do.
  static let switchOverhang: CGFloat = Platform.pick(mac: 0, mobile: 2)
  static let smallButton: CGFloat = Platform.pick(mac: 24, mobile: 36)
  static let smallButtonPadding: CGFloat = Platform.pick(mac: Spacing.m, mobile: Spacing.l)
  /// How far past its edge a small button takes a touch, which makes its 36 pt a finger's 44 on iOS.
  static let touchRoom: CGFloat = Platform.pick(mac: 0, mobile: 4)
  /// How tall a touch the words at the end of a group's title take: a finger's 44 pt on iOS. And how far up that is
  /// moved there, as in the middle of the title's line, 16 pt at the smallest text, it would reach 6 pt past the 8
  /// under the title, over the group.
  static let titleActionTouch = smallButton + touchRoom * 2
  static let titleActionLift: CGFloat = Platform.pick(mac: 0, mobile: 6)
  /// The circle beside a small title, as on the card of the Mac's windows, and how far past its edge it takes a touch:
  /// two of them ``miniGap`` apart meet there, each a finger's 44 pt wide on iOS.
  static let miniButton: CGFloat = Platform.pick(mac: 20, mobile: 28)
  static let miniTouchRoom: CGFloat = Platform.pick(mac: 0, mobile: 8)
  static let miniGap: CGFloat = Platform.pick(mac: 8, mobile: 16)
  static let largeButton: CGFloat = Platform.pick(mac: 28, mobile: 44)
  /// The round button that closes a sheet on iOS, a finger wide.
  static let closeButton: CGFloat = 44
  static let largeButtonPadding: CGFloat = Platform.pick(mac: 16, mobile: 20)
  /// The least a large button spreads, where it has a least.
  static let largeButtonMinWidth: CGFloat? = Platform.pick(mac: nil, mobile: 128)
  /// A page's main action, such as opening the Mac it shows: its height, its words' inset, and the least it spreads.
  static let pageButton: CGFloat = Platform.pick(mac: 38, mobile: 50)
  static let pageButtonPadding: CGFloat = Platform.pick(mac: 24, mobile: 32)
  static let pageButtonMinWidth: CGFloat = Platform.pick(mac: 180, mobile: 280)
  /// The main button at the foot of an introduction page: taller than a page's, as it is the one thing to press in a
  /// whole window.
  static let introductionButton: CGFloat = Platform.pick(mac: 46, mobile: 52)
  static let buttonShadow = 0.06
  static let buttonShadowRadius: CGFloat = 0.75
  /// How far a control's shadow falls.
  static let shadowDrop: CGFloat = 1
  static let pressedDarken = -0.08
  /// How much white the accent takes in dark for words that are a button: the system's blue then stands 4.5 to 1 on a
  /// row's capsule of the introduction, where alone it stands 2.6 to 1, and 5.9 on the accent's wash on a card, 5.2
  /// while that is held, where alone it stands 4.2 and 3.7 to 1 (measured on macOS 27).
  static let accentInkLight: CGFloat = 0.4
  /// How much black it takes in light: the system's blue then stands 5.1 to 1 on a row's capsule, 4.7 while that is
  /// held, and 6.4 on the page, where alone it stands 3.2, 2.9 and 4.0 to 1; and 5.6 on the accent's wash on a card,
  /// 5.1 while that is held, where alone it stands 3.1 and 2.8 to 1 (measured on macOS 27).
  static let accentInkDark: CGFloat = 0.25
  /// How much black the red of words that can't be undone takes in light.
  static let destructiveInkDark: CGFloat = 0.2
  static let disabled = 0.4
  static let onIcon: CGFloat = 12
  static let dot: CGFloat = Platform.pick(mac: 6, mobile: 7)
  static let dotGap: CGFloat = 6
  static let segmentGap: CGFloat = 6
  /// A segment in a header control, and the round buttons beside it: the capsule less its inner inset.
  static let segment = ViewerLayout.control - Spacing.xxs * 2
  /// A segment in iOS's bar: the bar's button less the same inset, so the switch is as tall as the round buttons beside
  /// it.
  static let barSegment = ViewerLayout.barButton - Spacing.xxs * 2
  /// The raised segment's shadow.
  static let segmentShadow = 0.14
  static let chip: CGFloat = Platform.pick(mac: 32, mobile: 44)
  static let noteChip: CGFloat = 28
  /// Whether a note over the picture runs on to more lines where its picture is too narrow for one, as a phone's is: on
  /// iOS only, so the Mac's notes stay as they are.
  static let notesWrap = Platform.pick(mac: false, mobile: true)
  /// The corners of a note that runs on to more lines: those of a one-line note's capsule.
  static let wrappedNoteCorner = noteChip / 2
  /// Over and under its words then.
  static let wrappedNotePadding = Spacing.s
  /// The least over and under a control's words on iOS, so two lines keep clear of its edges; one line's height leaves
  /// more.
  static let wrappedButtonPadding: CGFloat = Platform.pick(mac: 0, mobile: 6)
  /// The largest text size a note over the picture takes once it runs on to more lines, and the control hint takes:
  /// past it a phone's picture has no room for their lines and their words are cut.
  static let noteLargestText = DynamicTypeSize.accessibility1
  static let chipPadding: CGFloat = 14
  static let keyCap: CGFloat = 18
  static let keyCapPadding: CGFloat = 6
  static let keyCapRadius: CGFloat = 6
  static let keyTracking: CGFloat = 0.6
}
