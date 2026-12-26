import SwiftUI

/// Settings' sizes.
public enum SettingsLayout {
  /// The Mac's Settings window, the same on every page, whose longer ones scroll.
  public static let window = CGSize(width: 900, height: 640)
  /// How tall the previews draw a sheet's page of iOS's.
  static let sheetHeight: CGFloat = 612
  /// How wide rows on a group are drawn in the previews of each.
  static let formWidth: CGFloat = 616
  /// The sidebar's width, past which the page starts.
  public static let sidebarWidth: CGFloat = 236
  /// The sidebar's inset from the window's sides, and where it starts, clear of the window buttons.
  static let sidebarInset: CGFloat = 10
  static let sidebarTop: CGFloat = 56
  /// This Mac at the sidebar's top: its row's least height and the room over and under its words, which a name on two
  /// lines grows it by, its corner and inset, the room its icon takes, the gap after it and under its name, and the
  /// room under the row.
  static let thisMacHeight: CGFloat = 52
  static let thisMacRoom: CGFloat = 8
  static let thisMacRadius: CGFloat = 11
  static let thisMacInset: CGFloat = 10
  static let thisMacIcon: CGFloat = 32
  static let thisMacGap: CGFloat = 6
  static let thisMacLineGap: CGFloat = 1
  static let thisMacFoot: CGFloat = 14
  /// The least of its size this Mac's name is set at before it is cut short, so "Theodora's MacBook Pro" shows whole.
  static let thisMacLeastScale: CGFloat = 0.85
  /// A section's row in the sidebar: its height, corner and inset, its icon and the gap after it, the gap between two
  /// rows, and between two groups of them.
  static let sectionHeight: CGFloat = 30
  static let sectionRadius: CGFloat = 7
  static let sectionInset: CGFloat = 10
  static let sectionIcon: CGFloat = 20
  static let sectionGap: CGFloat = 8
  static let sectionStep: CGFloat = 2
  static let sectionGroupGap: CGFloat = 16
  /// The title band over a page: its inset, and the gap between Back and Forward and the page's name.
  static let headerInset: CGFloat = 8
  static let headerGap = Spacing.l
  /// Back and Forward in their capsule: a button's width, the capsule's height, and the line between the two.
  static let stepWidth: CGFloat = 36
  static let stepHeight: CGFloat = 34
  static let stepLine: CGFloat = 18
  /// A page under the title band: its inset, and the gap between its groups.
  static let pageInset = EdgeInsets(top: Spacing.m, leading: Spacing.xl, bottom: Spacing.xl, trailing: Spacing.xl)
  static let groupGap: CGFloat = 28
  /// A group there: its corner, and the gap between it and its title or its footnote.
  static let groupRadius: CGFloat = 11
  static let titleGap: CGFloat = 9
  /// A row in a group there: its inset, its least height, and the gap before its control.
  static let rowInset = EdgeInsets(top: 8, leading: Spacing.m, bottom: 8, trailing: Spacing.m)
  static let rowHeight: CGFloat = 40
  static let rowGap = Spacing.m
  /// A problem's row under the row it belongs to: its inset.
  static let problemInset = EdgeInsets(top: Spacing.s, leading: Spacing.m, bottom: Spacing.s, trailing: Spacing.m)
  /// The first row of General: its icon, the gap after it, and the row's height.
  static let headIcon: CGFloat = 34
  static let headGap: CGFloat = 11
  static let headHeight: CGFloat = 58
  /// A card of its own on a page, as one of two side by side: its inset, the gap between two, and between its parts.
  static let cardInset: CGFloat = 14
  static let cardGap: CGFloat = 12
  static let cardPartGap: CGFloat = 12
  /// A drawing's ground inside a card or a group, a step back to the page's: its corner.
  static let insetRadius: CGFloat = 8
  /// The outline round the one chosen of a few tiles: its width.
  static let chosenLine: CGFloat = 2
  /// This Mac at the head of its page: macOS's picture of it, the gap after that, between its lines, over Edit…, and
  /// the head's inset.
  static let macPicture: CGFloat = 112
  static let macGap: CGFloat = 20
  static let macLineGap: CGFloat = 6
  static let macEditLift: CGFloat = 4
  static let macInset = EdgeInsets(top: 20, leading: 22, bottom: 20, trailing: 22)
  /// The card that pairs an iPhone or iPad: the code's ghost, how much of its own size that is, and the gap after it.
  static let pairGhost: CGFloat = 92
  static let pairGhostScale = pairGhost / PairCodeLayout.shown
  static let pairGap: CGFloat = 14
  /// What a new device may do, as two tiles: a tile's height, and the gap between its symbol and its name.
  static let choiceHeight: CGFloat = 78
  static let choiceGap: CGFloat = 6
  /// Where the status colour shows, drawn small: the room over and under the four, and between each and its caption.
  static let placesInset: CGFloat = 18
  static let placeGap: CGFloat = 7
  /// The menu bar there: its height, corner and inset, the gap between what stands in it, the lines that stand for
  /// menus, each this wide, their height, and the dots that stand for other items.
  static let barHeight: CGFloat = 26
  static let barRadius: CGFloat = 7
  static let barInset: CGFloat = 10
  static let barGap: CGFloat = 8
  static let barMenus: [CGFloat] = [18, 26, 14]
  static let barMenu: CGFloat = 5
  static let barDot: CGFloat = 6
  /// The picture with the colour round it there: its size and corner.
  static let placePicture = CGSize(width: 108, height: 62)
  static let placePictureRadius: CGFloat = 7
  /// The switch between Watch and Control there: a segment's height and inset.
  static let placeSegment: CGFloat = 24
  static let placeSegmentInset: CGFloat = 10
  /// The row of who is using this Mac there: its height, corner and inset, its tile with that tile's corner, and the
  /// gap after the tile.
  static let placeRow: CGFloat = 34
  static let placeRowRadius: CGFloat = 8
  static let placeRowInset: CGFloat = 8
  static let placeTile: CGFloat = 24
  static let placeTileRadius: CGFloat = 6
  static let placeTileGap: CGFloat = 7
  /// A colour to choose: its tile with its corner, Echo's mark on it, the room between the tile and the outline round
  /// the chosen one, and the gap over its name.
  static let colorTile: CGFloat = 44
  static let colorTileRadius: CGFloat = 11
  static let colorMark: CGFloat = 15
  static let colorRoom: CGFloat = 4
  static let colorGap: CGFloat = 6
  /// How many paired devices stand in a line on Devices.
  static let deviceColumns = 2
  /// A paired device's card on Devices: its symbol's tile, the gap after it, and between its lines and its chips.
  static let deviceCardTile: CGFloat = 44
  static let deviceCardGap: CGFloat = 11
  static let deviceCardPartGap: CGFloat = 14
  /// A chip of what a device may do: its height and inset, the gap after its symbol, and between two chips.
  static let chipHeight: CGFloat = 24
  /// A chip's corner. Under half its height, as a capsule's outline at this size draws a tick at each end (macOS 27.0).
  static let chipRadius: CGFloat = 8
  static let chipInset: CGFloat = 9
  static let chipSymbolGap: CGFloat = 5
  static let chipGap: CGFloat = 6
  /// How strongly a chip that is off is drawn, of one that is on.
  static let chipOff = 0.55
  /// The room a paired device's symbol takes in a row, on the main window's card.
  static let deviceTile: CGFloat = 26
  /// The most lines a device's name takes there, and this Mac's in the sidebar: two, so devices named alike but for
  /// their last word are told apart.
  static let deviceNameLines = 2
  /// The circle under the chevrons of a menu's choice.
  static let choiceCircle: CGFloat = 20
  /// The stats drawn over their switch on Picture: the room over and under them on their ground, that ground's inset
  /// in the group, and how strongly they are drawn while the switch is off.
  static let statsRoom: CGFloat = 34
  static let statsInset: CGFloat = 12
  static let statsOff = 0.55
  /// How many columns those stats stand in.
  static let statsColumns = 2
  /// The frames a second beside Save Energy's switch: the badge's height and inset, and the gap round its arrow.
  static let framesHeight: CGFloat = 24
  static let framesInset: CGFloat = 10
  static let framesGap: CGFloat = 6
  /// The control shortcut's keys on Keyboard: the room over and under them, and the gap round the plus between two.
  static let grandKeysRoom: CGFloat = 32
  static let grandKeyGap: CGFloat = 10
  /// A key there: its height, its least width, its words' inset, its corner, and the edge under it.
  static let grandKeyHeight: CGFloat = 60
  static let grandKeyLeast: CGFloat = 60
  static let grandKeyInset: CGFloat = 18
  static let grandKeyRadius: CGFloat = 11
  static let grandKeyEdge: CGFloat = 3
  /// The drawing over a switch on a card of Keyboard: its height, and the gap between two shortcuts in it.
  static let cardPicture: CGFloat = 104
  static let shortcutsGap: CGFloat = 10
  /// Zoom to Type's drawing: small text as lines, each this wide, their height and the gap between them, the gap
  /// round the arrow, and the word typed large on its ground, with that ground's height, inset and corner.
  static let zoomLines: [CGFloat] = [34, 26, 30]
  static let zoomLine: CGFloat = 2.5
  static let zoomLineGap: CGFloat = 3
  static let zoomGap: CGFloat = 12
  static let zoomWord: CGFloat = 46
  static let zoomWordInset: CGFloat = 12
  static let zoomWordRadius: CGFloat = 8
  /// The caret after that word: its width and height.
  static let zoomCaret = CGSize(width: 1.5, height: 24)
  /// A permission's card: its inset, its tile, the gap between its parts, and the room over its name.
  static let permissionInset: CGFloat = 20
  static let permissionTile: CGFloat = 56
  static let permissionGap: CGFloat = 12
  static let permissionNameLift: CGFloat = 10
  /// On, where a permission is allowed, on its green wash: the capsule's height and inset.
  static let onHeight: CGFloat = 24
  static let onInset: CGFloat = 10
  /// How to turn a permission on: the steps' inset in their card, the gap between two, a step's number in its circle,
  /// the gap after it, and how far the number's middle stands over the words' first baseline.
  static let stepsInset: CGFloat = 20
  static let stepsGap: CGFloat = 14
  static let stepNumber: CGFloat = 28
  static let stepGap: CGFloat = 9
  static let stepLift: CGFloat = 4.5
  /// The room over and under the words that stand in the list's place while nothing is paired.
  static let emptyInset: CGFloat = 26
  /// The one column of a sheet's page on iOS: its widest, and its inset, the same from every side.
  static let column: CGFloat = 624
  static let columnInset = Spacing.xl
  /// The most the line at the foot of Settings on iOS takes across, so its sentences stand in two lines of like
  /// length under the app's name on an iPhone, and never run the width of an iPad's sheet.
  static let footWidth: CGFloat = 260
  /// Between a sheet's parts on iOS.
  static let partGap = Spacing.l
  /// A row in a group on the main window's card: its inset, its least height, its tile, the gap after the tile, and a
  /// Mac's round tile.
  static let cardRowInset = EdgeInsets(top: Spacing.s, leading: 10, bottom: Spacing.s, trailing: 10)
  static let cardRowHeight: CGFloat = 36
  static let cardRowTile: CGFloat = 20
  static let cardRowGap: CGFloat = 10
  static let cardDeviceTile: CGFloat = 26
  /// A panel of its own on a sheet's page, as the shortcut's: its corner.
  static let panelRadius: CGFloat = 14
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
  /// The same key in a row of the Mac's Settings.
  static let smallKeySide: CGFloat = 24
  static let smallKeyInset: CGFloat = 5
  static let smallKeyGap = Spacing.xs
}
