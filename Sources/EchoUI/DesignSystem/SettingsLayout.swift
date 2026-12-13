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
  static let sectionCorner: CGFloat = 8
  /// Between the sidebar's groups of sections.
  static let groupGap: CGFloat = 13
  /// This device's tile on iOS's first page.
  static let thisMacTile: CGFloat = 36
  /// The version at the sidebar's foot, in line with the sections' tiles.
  static let footInset = EdgeInsets(top: 0, leading: sectionInset, bottom: 14, trailing: sectionInset)
  /// What stands between "Settings" and the section in the title band, and the gap either side of it.
  static let crumbSeparator = "/"
  static let crumbGap: CGFloat = 7
  /// The card's width beside the sidebar, which a page not shown is kept laid out at, so the sidebar sliding lays out
  /// only the page shown.
  static let restingCard = size.width - MainLayout.sidebarWidth - WindowChrome.cardInset
  /// The card's one column: its widest, and its inset. On iOS the column is a sheet's, the same from every side.
  static let column: CGFloat = 620
  static let columnInset = Platform.pick(
    mac: EdgeInsets(top: 28, leading: Spacing.xxxl, bottom: 26, trailing: Spacing.xxxl),
    mobile: EdgeInsets(top: Spacing.xl, leading: Spacing.xl, bottom: Spacing.xl, trailing: Spacing.xl)
  )
  /// Between a section's title and the line under it, and between its parts.
  static let leadGap: CGFloat = 5
  static let partGap = Spacing.l
  /// A panel of its own in the column, as This Mac's and the shortcut's: its corner.
  static let panelRadius: CGFloat = 14
  /// This Mac's panel: its inset, the gap between its parts, This Mac drawn large, and its symbol.
  static let thisMacPanelInset = EdgeInsets(top: 14, leading: Spacing.l, bottom: 14, trailing: Spacing.l)
  static let thisMacPanelGap = Spacing.l
  static let thisMacPanelTile: CGFloat = 64
  static let thisMacPanelSymbol: CGFloat = 32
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
