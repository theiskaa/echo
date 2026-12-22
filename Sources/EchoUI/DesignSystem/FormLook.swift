import SwiftUI

/// How a group of rows is drawn: on the Mac, a sheet's icons and labels at the Mac's sizes, as in Settings.
/// Another stands on a page's ground with round tiles, where the group is itself the card and a row is a finger's
/// height, as on iOS's pages. Another is a page's on a sheet that opens pages, as Settings' on iOS: its rows stand as
/// close as a list's on iOS, with settings' icons, and their names are in running text.
enum FormLook {
  /// On the Mac: on the main window's card, as Settings', and in Setup.
  case card
  /// On a page's ground.
  case page
  /// On the ground of a sheet's page.
  case sheet

  /// Between a row's tile, its words and its control, where a look has no gap of its own (``tileGap``).
  static let rowGap = Spacing.m
  /// What a row's tile grows by where text grows: the text style that grows least, so the tile grows beside its words
  /// without taking their room.
  static let tileGrowth = Font.TextStyle.largeTitle
  /// A device's symbol on its round tile, as a share of the tile's side, where a setting's tile is an icon.
  static let deviceSymbolShare: CGFloat = 0.55

  /// The group's ground.
  var ground: Color {
    switch self {
    case .card: Colors.group
    case .page, .sheet: Colors.listCard
    }
  }

  /// Between a row's tile, its words and its control: a little closer on the Mac.
  var tileGap: CGFloat {
    switch self {
    case .page, .sheet: Self.rowGap
    case .card: SettingsLayout.rowGap
    }
  }

  /// The shape of the tile before a row's name: a setting's icon in Settings, on the Mac and iOS's sheet alike.
  var tileShape: Tile.Shape {
    switch self {
    case .card, .sheet: .icon
    case .page: .circle
    }
  }

  /// The tile's side: a setting's icon is 20 in the Mac's Settings, and on iOS's sheet as large as a section's.
  var tile: CGFloat {
    switch self {
    case .page: ControlLayout.tile
    case .card: SettingsLayout.rowTile
    case .sheet: IconLayout.icon
    }
  }

  /// A Mac's tile in a row: a little larger than a setting's icon in the Mac's Settings, as large as the home's rows
  /// have it on a page, and as large as the look's own tile elsewhere.
  var deviceTile: CGFloat {
    switch self {
    case .sheet: tile
    case .card: SettingsLayout.deviceTile
    case .page: HomeLayout.tile
    }
  }

  /// The corner and the symbol's size of a Mac's tile where it is a square of its own, as the home's rows on iOS draw
  /// a Mac, so a Mac looks the same on every page; nil where a Mac's tile is the look's.
  var deviceSquare: (corner: CGFloat, icon: CGFloat)? {
    switch self {
    case .card, .sheet: nil
    case .page: (HomeLayout.tileCorner, HomeLayout.tileIcon)
    }
  }

  /// The round tile of the device the person is at, heading Settings (``DeviceSummaryCard``), and that row's least
  /// height and name: larger and bold in the Mac's Settings, as System Settings' own account row; elsewhere a row's.
  var summaryTile: CGFloat {
    switch self {
    case .page, .sheet: tile
    case .card: SettingsLayout.summaryTile
    }
  }

  var summaryHeight: CGFloat {
    switch self {
    case .page, .sheet: 0
    case .card: SettingsLayout.summaryHeight
    }
  }

  var summaryName: Font {
    switch self {
    case .page, .sheet: Typography.headline
    case .card: Typography.summaryName
    }
  }

  /// A row's inset.
  var rowInset: EdgeInsets {
    switch self {
    case .card: SettingsLayout.rowInset
    case .page: EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: 14)
    case .sheet: EdgeInsets(top: 10, leading: Spacing.l, bottom: 10, trailing: Spacing.l)
    }
  }

  /// A row's least height.
  var rowHeight: CGFloat {
    switch self {
    case .card: SettingsLayout.rowHeight
    case .page: 64
    case .sheet: 52
    }
  }

  /// A row's name in words: a name's type, running text on a sheet's page, as a list's row on iOS has it, or a
  /// form's regular type in the Mac's Settings.
  var name: Font {
    switch self {
    case .page: Typography.name
    case .card: Typography.settingName
    case .sheet: Typography.body
    }
  }

  /// A row's detail.
  var detail: Font {
    Typography.caption
  }

  /// Between a row's name and its detail.
  var detailGap: CGFloat {
    switch self {
    case .card: Typography.lineGap
    case .page, .sheet: Spacing.xxs
    }
  }

  /// The group's title.
  var title: Font {
    switch self {
    case .card: Typography.groupLabel
    case .page, .sheet: Typography.section
    }
  }

  /// Between the title and the group, and between the group and its footnote.
  var titleGap: CGFloat {
    switch self {
    case .page, .sheet: Spacing.s
    case .card: SettingsLayout.labelGap
    }
  }

  /// The title's ink: the label's colour in the Mac's Settings, quiet elsewhere.
  var titleStyle: HierarchicalShapeStyle {
    switch self {
    case .card: .primary
    case .page, .sheet: .secondary
    }
  }

  /// How far the group's title and footnote stand in from its sides: as far as its rows, so they start where the rows
  /// do.
  var titleInset: CGFloat {
    rowInset.leading
  }

  /// The room above and below a sentence that stands in a row's place, such as that a list is empty. None on the Mac,
  /// where a row's least height is its room; a page's sentence may run to several lines over a button.
  var noteInset: CGFloat {
    switch self {
    case .card: 0
    case .page, .sheet: Spacing.l
    }
  }

  /// Where the lines between rows start and end: under the words, past the tile, which is `tile` wide; where the rows
  /// have no tile, where their words start.
  func separator(tile: CGFloat?) -> EdgeInsets {
    let past = tile.map { $0 + tileGap } ?? .zero
    return EdgeInsets(top: 0, leading: rowInset.leading + past, bottom: 0, trailing: rowInset.trailing)
  }
}
