import SwiftUI

/// Settings' and Setup's sizes.
public enum SettingsLayout {
  /// Settings' window, as it first opens; as System Settings', it keeps its width and grows taller.
  public static let size = CGSize(width: 912, height: 612)
  /// The least Settings' window shrinks to: its sidebar's sections and a page's first groups.
  public static let leastHeight: CGFloat = 480
  /// Setup's width.
  public static let setupWidth: CGFloat = 560
  /// Setup's icon, and the room above it.
  static let heroIcon: CGFloat = 64
  static let heroTop: CGFloat = 40
  /// A row of what Setup still needs: a row's inset with more room over and under it, as it comes first.
  static let stepInset = EdgeInsets(top: 14, leading: wordsInset, bottom: 14, trailing: wordsInset)
  /// The search at the sidebar's top: its height, as a section's row stands, the room before its words, its glyph,
  /// and the gap under it.
  static let searchHeight: CGFloat = 32
  static let searchInset: CGFloat = 10
  static let searchGlyph: CGFloat = 13
  static let searchGap: CGFloat = 14
  /// A section's row in the sidebar: 36 high, its rows touching, a 24-point icon, and 10 between the icon and the
  /// name.
  static let sectionRow: CGFloat = 36
  static let sectionTile: CGFloat = 24
  static let sectionGap: CGFloat = 10
  /// A name the search found on a section's page, under the section: its row's height, and its words indented to the
  /// section's name.
  static let foundRow: CGFloat = 28
  static let foundIndent = sectionTile + sectionGap
  /// Between the sidebar's groups of sections.
  static let groupGap: CGFloat = 16
  /// The version at the sidebar's foot, in line with the sections' tiles.
  static let footInset = EdgeInsets(top: 0, leading: MainLayout.rowInset, bottom: 4, trailing: MainLayout.rowInset)
  /// Between the previous and next section's buttons and the section's name, in the title band.
  static let barGap: CGFloat = 12
  /// The page's width beside the sidebar, which a page not shown is kept laid out at, so the sidebar sliding lays out
  /// only the page shown.
  static let restingPage = size.width - MainLayout.sidebarWidth - WindowChrome.cardInset
  /// The page's one column: its widest, and its inset, the same from every side. On the Mac it fills the card.
  static let column: CGFloat = 624
  static let columnInset = Spacing.xl
  /// The most the line at the foot of Settings on iOS takes across, so its sentences stand in two lines of like
  /// length under the app's name on an iPhone, and never run the width of an iPad's sheet.
  static let footWidth: CGFloat = 260
  /// Where the words of a page start inside its column: its first line, its groups' labels and its rows' tiles.
  static let wordsInset: CGFloat = 10
  /// Between the line saying what a section is for and the page's first part, a little less than between its parts,
  /// which stand the same apart whether a group has a label over it or not, as System Settings' do; on iOS, a sheet's
  /// parts.
  static let leadGap = Spacing.l
  static let partGap = Platform.pick(mac: Spacing.xl, mobile: Spacing.l)
  /// A row in a group on the Mac's Settings: its inset, its least height, its tile, the gap after the tile, and a
  /// Mac's round tile.
  static let rowInset = EdgeInsets(top: Spacing.s, leading: wordsInset, bottom: Spacing.s, trailing: wordsInset)
  static let rowHeight: CGFloat = 36
  static let rowTile: CGFloat = 20
  static let rowGap: CGFloat = 10
  static let deviceTile: CGFloat = 26
  /// This Mac's row at the top of Sharing: its least height and its round tile.
  static let summaryHeight: CGFloat = 64
  static let summaryTile: CGFloat = 40
  /// A Mac's card on Macs: two across, the gap between them, the room inside, the gap between its parts, the one under
  /// its line, and its round tile with its symbol.
  static let cardColumns = Array(repeating: GridItem(.flexible(), spacing: cardGap), count: 2)
  static let cardGap: CGFloat = 10
  static let cardInset: CGFloat = 12
  static let cardPartGap: CGFloat = 12
  static let cardLineGap: CGFloat = 10
  static let cardTile: CGFloat = 36
  static let cardSymbol: CGFloat = 18
  /// The most lines a Mac's name takes on its card: two, so Macs named alike but for their last word are told apart.
  static let cardNameLines = 2
  /// A group's label on the Mac's Settings: its gap to the group under it, which its footnote keeps too.
  static let labelGap = Spacing.s
  /// A panel of its own in the column, as the shortcut's: its corner, a group's on the Mac.
  static let panelRadius = Platform.pick(mac: Radius.group, mobile: 14)
  /// The shortcut's panel: its inset and the gap between its parts.
  static let keysInset = EdgeInsets(top: 22, leading: 18, bottom: 22, trailing: 18)
  static let keysGap: CGFloat = 10
  /// A key drawn large, as the shortcut's: its height, its least width, its words' inset, its corner, the edge under
  /// it, and the gap between keys.
  static let keyHeight: CGFloat = 36
  static let keyLeast: CGFloat = 40
  static let keyInset = Spacing.m
  static let keyRadius: CGFloat = 6
  static let keyEdge: CGFloat = 1.5
  static let keyGap: CGFloat = 6
  /// About: the icon, the room above it, and the note's widest line.
  static let aboutIcon: CGFloat = 88
  static let aboutTop: CGFloat = 36
  static let aboutGap: CGFloat = 10
  static let aboutNote: CGFloat = 320
}
