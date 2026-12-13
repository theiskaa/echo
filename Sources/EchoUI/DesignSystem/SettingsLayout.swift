import SwiftUI

/// Settings' and Setup's sizes.
public enum SettingsLayout {
  /// Settings' window.
  public static let size = CGSize(width: 912, height: 612)
  /// Setup's width.
  public static let setupWidth: CGFloat = 560
  /// Setup's icon, and the room above it.
  static let heroIcon: CGFloat = 72
  static let heroTop: CGFloat = 40
  /// A section's row in the sidebar: 32 high, its rows touching, a 20-point icon 5 in from its highlight's edge, 8
  /// between the icon and the name, and the highlight's corner.
  static let sectionRow: CGFloat = 32
  static let sectionTile: CGFloat = 20
  static let sectionInset: CGFloat = 5
  static let sectionGap: CGFloat = 8
  static let sectionCorner: CGFloat = 9
  /// Between the sidebar's groups of sections.
  static let groupGap: CGFloat = 13
  /// The version at the sidebar's foot, in line with the sections' tiles.
  static let footInset = EdgeInsets(top: 0, leading: sectionInset, bottom: 14, trailing: sectionInset)
  /// The page's width beside the sidebar, which a page not shown is kept laid out at, so the sidebar sliding lays out
  /// only the page shown.
  static let restingPage = size.width - MainLayout.sidebarWidth
  /// The page's one column: its widest, and its inset. On the Mac it fills the room beside the sidebar, its groups 10
  /// from the sidebar's edge and room for the scroller at the other; on iOS the column is a sheet's, the same from
  /// every side.
  static let column: CGFloat = 638
  static let columnInset = Platform.pick(
    mac: EdgeInsets(top: 0, leading: 10, bottom: Spacing.xxl, trailing: 28),
    mobile: EdgeInsets(top: Spacing.xl, leading: Spacing.xl, bottom: Spacing.xl, trailing: Spacing.xl)
  )
  /// Where the words of a page start inside its column: its first line, its groups' labels and its rows' tiles.
  static let wordsInset = Spacing.m
  /// The section's name in the title band, beside the sidebar: in line with the page's words.
  static let headerInset = columnInset.leading + wordsInset
  /// Between the line saying what a section is for and the page's first part, and between its parts: on the Mac a
  /// group's label adds its own room above it (``labelRoom``); on iOS, a sheet's parts stand further apart.
  static let leadGap: CGFloat = 10
  static let partGap = Platform.pick(mac: 10, mobile: Spacing.l)
  /// The room under This Mac's group at the top of Sharing, which stands apart from the settings under it.
  static let summaryRoom: CGFloat = 6
  /// A row in a group on the Mac's Settings: its inset, its least height, its tile, the gap after the tile and after
  /// its words, and a device's round tile, as This Mac's at the top of Sharing.
  static let rowInset = EdgeInsets(top: Spacing.s, leading: wordsInset, bottom: Spacing.s, trailing: wordsInset)
  static let rowHeight: CGFloat = 44
  static let rowTile: CGFloat = 24
  static let rowGap: CGFloat = 10
  static let deviceTile: CGFloat = 32
  /// A group's label on the Mac's Settings: the room it adds above it, and its gap to the group under it, which its
  /// footnote keeps too.
  static let labelRoom = Spacing.s
  static let labelGap: CGFloat = 6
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
