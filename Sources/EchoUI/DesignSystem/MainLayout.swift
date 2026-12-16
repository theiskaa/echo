import SwiftUI

/// The main window's sizes.
public enum MainLayout {
  /// The sidebar: its rows 216 across inside its 10-point sides.
  static let sidebarWidth: CGFloat = 236
  /// The sidebar's inset at its sides, which its rows' capsules keep to.
  static let sidebarInset: CGFloat = 10
  /// A row: its tile and 8 above and below it on the Mac, 10 on iOS.
  static let rowHeight = ControlLayout.macRow
  static let rowGap = Spacing.xxs
  /// A row's content inset inside its capsule.
  static let rowInset = ControlLayout.macRowInset
  /// Between a row's tile and its words.
  static let iconGap = ControlLayout.macRowGap
  /// A section's heading: in line with the rows' tiles, 6 above the rows under it.
  static let headingInset = EdgeInsets(top: Spacing.xs, leading: rowInset, bottom: 6, trailing: rowInset)
  /// Above a section's heading after another section.
  static let sectionGap: CGFloat = 14
  /// Round the gear at the sidebar's foot.
  static let footInset = EdgeInsets(top: 10, leading: 14, bottom: Spacing.m, trailing: 14)
  /// The plus in "Add a Mac…"'s dashed ring, and the ring's line.
  static let addPlus: CGFloat = Platform.pick(mac: 12, mobile: 14)
  static let addRing: CGFloat = Platform.pick(mac: 1.2, mobile: 1.5)
  static let addDash: [CGFloat] = [3, 2]
  /// The sidebar toggle and the gear: a symbol alone in a circle.
  static let toggleSide: CGFloat = 28
  static let glyph: CGFloat = 15
  /// From the window buttons to the sidebar toggle beside them.
  public static let lightsGap: CGFloat = 10
  /// Between the sidebar toggle and the header's words while the sidebar is hidden.
  static let toggleClearance = Spacing.s
  /// The header's inset at its sides, and between its parts.
  static let headerInset: CGFloat = 14
  static let headerGap: CGFloat = 10
  /// The header's name's priority over its state, whose own is the default 0, when both can't have their room. On the
  /// Mac the name keeps its room, and the state is cut first. On iOS the two share the room, so a short one stays
  /// whole and the longer is cut at its end, and neither is cut to nothing.
  static let headerNamePriority: Double = Platform.pick(mac: 1, mobile: 0)
  /// The room round a header control in the title band: from the window's top edge to it, from it to the card under
  /// the band, and from the last one to the window's trailing edge.
  static let headerRoom = WindowChrome.centreLine - ViewerLayout.control / 2
  /// The header's trailing inset over the card, so its last control stands ``headerRoom`` from the window's edge.
  static let headerTrailing = headerRoom - WindowChrome.cardInset
  /// Between the header's groups of controls: a unified toolbar's gap between its items, measured.
  static let controlGap = Spacing.s
  /// The picture's inset inside the card, at every side.
  static let stageInset: CGFloat = 10
  /// The picture's corner on the stage; square in full screen. On iOS the picture is a card of its own, with a
  /// card's rounder corner.
  public static let screenRadius: CGFloat = Platform.pick(mac: 6, mobile: 10)
  /// The text input the on-screen keyboard types into, on the picture: a caret's size, at about a line of text on the
  /// Mac.
  public static let typingCaret = CGSize(width: 2, height: 20)
  /// A page's widest line, and how far above the middle it stands.
  static let pageWidth: CGFloat = 420
  static let pageLift: CGFloat = Platform.pick(mac: 80, mobile: 114)
  static let pageGap = Spacing.m
  /// A Mac drawn on its page, and the badge on its corner. On iOS the Mac stands on a tile, as on the home's rows and
  /// card, grown to the page: its side, its corner and its symbol.
  static let pageDevice = Platform.pick(mac: CGSize(width: 150, height: 112), mobile: CGSize(width: 88, height: 88))
  static let pageTileCorner: CGFloat? = Platform.pick(mac: nil, mobile: 24)
  static let pageTileIcon: CGFloat = 44
  static let pageBadge: CGFloat = Platform.pick(mac: 28, mobile: 34)
  static let pageBadgeIcon: CGFloat = Platform.pick(mac: 14, mobile: 18)
  static let pageBadgeRing: CGFloat = 4
  /// Where the page's badge sits: 2 in from the Mac's right edge, 6 up from its bottom. On iOS, where the Mac stands on
  /// its tile, 10 out past the tile's edge and 14 up.
  static let pageBadgeOffset = Platform.pick(mac: CGSize(width: -2, height: -6), mobile: CGSize(width: 10, height: -14))
  /// The open Mac's still on its page, in place of the Mac drawn large: the shape of a MacBook's screen, its corner and
  /// its edge.
  static let pageStill = CGSize(width: 208, height: 130)
  static let pageStillCorner: CGFloat = 10
  static let pageStillEdge: CGFloat = 1
  /// The group of a Mac's facts under Open on its page, as wide as a long address shortened in its middle needs.
  static let pageFactsWidth: CGFloat = 340
  /// How faded an offline Mac's page is drawn. Not at all on iOS, where the button that is off and the line under it
  /// are drawn to read on the page's grey ground, and the Mac in grey, the line and the button say it is offline.
  static let dimmed = Platform.pick(mac: 0.5, mobile: 1)
  /// The empty page's mark.
  static let pageMark: CGFloat = 64
  /// Between a page's name and the pencil after it.
  static let pencilGap = Spacing.xs
  /// Above the page's name, and above its button.
  static let pageTitleGap = Platform.pick(mac: Spacing.s, mobile: 10)
  static let openGap: CGFloat = Platform.pick(mac: 10, mobile: 16)
  /// The connecting mark's rings, the mark in them, and their line.
  static let rings: CGFloat = Platform.pick(mac: 84, mobile: 96)
  static let ringMark: CGFloat = 52
  static let ringWidth: CGFloat = 2
  static let ringCount = 3
  /// A ring's scale and opacity as it leaves the mark, and its scale as it goes. On iOS a ring goes before it reaches
  /// the title: at its widest its outer edge is 66 from the middle, (96 + 2) / 2 × 1.35, and the title 68 below it.
  static let ringFrom = 0.6
  static let ringTo = Platform.pick(mac: 1.9, mobile: 1.35)
  static let ringOpacity = 0.55
  /// Between the rings, the words and Cancel while connecting.
  static let connectingGap = Spacing.xl
  /// The switch prompt: its width, its inset, how far down the stage it stands, its corner and its gaps.
  static let promptWidth: CGFloat = 320
  static let promptPadding = Spacing.xl
  static let promptTop: CGFloat = 70
  static let promptRadius: CGFloat = 22
  static let promptGap = Spacing.m
  static let promptButtonGap = Spacing.s
  /// The control hint: its height, its inset, and how far up from the stage's bottom it stands.
  static let hintHeight: CGFloat = 32
  static let hintPadding: CGFloat = 14
  static let hintBottom: CGFloat = 22
  /// How far the hint, and a page, rise as they come in.
  static let hintRise: CGFloat = 8
  static let stageRise: CGFloat = 6
  /// The window's first size, as much of a small screen as it can take.
  public static let firstSize = CGSize(width: 1120, height: 728)
  /// The least the window can be made: room for the header's narrowest controls, and tall enough for a Mac's page.
  public static let leastSize = CGSize(width: 480, height: 360)
  /// How far past a threshold the window must go to cross back.
  static let fitRoom = Spacing.m
  /// The most the field for this device's name takes across over Open on a Mac's page: as wide as Open at its least.
  static let nameField = ControlLayout.pageButtonMinWidth
}
