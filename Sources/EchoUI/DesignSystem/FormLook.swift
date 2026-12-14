import SwiftUI

/// How a group of rows is drawn: on a window's ground with square tiles, as Setup's.
/// Another stands on a page's ground with round tiles, where the group is itself the card and a row is a finger's
/// height, as on iOS's pages. Another is a page's on a sheet that opens pages, as Settings' on iOS: its rows stand as
/// close as a list's on iOS, with settings' icons, and their names are in running text. The Mac's Settings draws that
/// sheet's look at the Mac's sizes: the same opaque groups, icons and labels, as macOS's own grouped form draws them,
/// with its rows, type, corners and controls.
enum FormLook {
  /// On the window's ground.
  case window
  /// On the Mac's Settings' pane: a sheet's look as macOS's own grouped form.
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
    case .window: Palette.group
    case .card: Palette.settingsGroup
    case .page, .sheet: Palette.listCard
    }
  }

  /// The group's hairline edge: none in the Mac's Settings, whose groups are told apart by their grey alone.
  var edge: Color {
    switch self {
    case .window, .page, .sheet: Palette.groupStroke
    case .card: .clear
    }
  }

  /// The group's corner.
  var corner: CGFloat {
    switch self {
    case .window, .page, .sheet: Radius.group
    case .card: SettingsLayout.groupCorner
    }
  }

  /// Between a row's tile, its words and its control: a little closer in the Mac's Settings.
  var tileGap: CGFloat {
    switch self {
    case .window, .page, .sheet: Self.rowGap
    case .card: SettingsLayout.rowGap
    }
  }

  /// The shape of the tile before a row's name: a setting's icon in Settings, on the Mac and iOS's sheet alike.
  var tileShape: Tile.Shape {
    switch self {
    case .window: .square
    case .card, .sheet: .icon
    case .page: .circle
    }
  }

  /// The tile's side: a setting's icon is 20 in the Mac's Settings, and on iOS's sheet as large as a section's.
  var tile: CGFloat {
    switch self {
    case .window, .page: ControlLayout.tile
    case .card: SettingsLayout.rowTile
    case .sheet: IconLayout.icon
    }
  }

  /// A Mac's round tile in a row: a little larger than a setting's icon in the Mac's Settings, and as large as one
  /// elsewhere.
  var deviceTile: CGFloat {
    switch self {
    case .window, .page, .sheet: tile
    case .card: SettingsLayout.deviceTile
    }
  }

  /// The round tile of the device the person is at, heading Settings (``DeviceSummaryCard``), and that row's least
  /// height and name: larger and bold in the Mac's Settings, as System Settings' own account row; elsewhere a row's.
  var summaryTile: CGFloat {
    switch self {
    case .window, .page, .sheet: tile
    case .card: SettingsLayout.summaryTile
    }
  }

  var summaryHeight: CGFloat {
    switch self {
    case .window, .page, .sheet: 0
    case .card: SettingsLayout.summaryHeight
    }
  }

  var summaryName: Font {
    switch self {
    case .window, .page, .sheet: Typography.headline
    case .card: Typography.summaryName
    }
  }

  /// A row's inset.
  var rowInset: EdgeInsets {
    switch self {
    case .window: EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: Spacing.l)
    case .card: SettingsLayout.rowInset
    case .page: EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: 14)
    case .sheet: EdgeInsets(top: 10, leading: Spacing.l, bottom: 10, trailing: Spacing.l)
    }
  }

  /// A row's least height.
  var rowHeight: CGFloat {
    switch self {
    case .window: ControlLayout.rowHeight
    case .card: SettingsLayout.rowHeight
    case .page: 64
    case .sheet: 52
    }
  }

  /// A row's name in words: a name's type, running text on a sheet's page, as a list's row on iOS has it, or a
  /// form's regular type in the Mac's Settings.
  var name: Font {
    switch self {
    case .window, .page: Typography.name
    case .card: Typography.settingName
    case .sheet: Typography.body
    }
  }

  /// A row's detail.
  var detail: Font {
    switch self {
    case .window, .card, .page, .sheet: Typography.caption
    }
  }

  /// Between a row's name and its detail.
  var detailGap: CGFloat {
    switch self {
    case .window, .card: Typography.lineGap
    case .page, .sheet: Spacing.xxs
    }
  }

  /// The group's title: a heading over a window's group, a quiet label over the others.
  var title: Font {
    switch self {
    case .window: Typography.headline
    case .card: Typography.groupLabel
    case .page, .sheet: Typography.section
    }
  }

  /// The room the title adds above the group, past the gap before it.
  var titleRoom: CGFloat {
    switch self {
    case .window, .page, .sheet: 0
    case .card: SettingsLayout.labelRoom
    }
  }

  /// Between the title and the group, and between the group and its footnote.
  var titleGap: CGFloat {
    switch self {
    case .window, .page, .sheet: Spacing.s
    case .card: SettingsLayout.labelGap
    }
  }

  /// The title's ink: the label's colour over a window's group and in the Mac's Settings, quiet elsewhere.
  var titleStyle: HierarchicalShapeStyle {
    switch self {
    case .window, .card: .primary
    case .page, .sheet: .secondary
    }
  }

  /// Whether the rows are cut to the group's corners, so a row lit as it is pressed, as one that opens a page, follows
  /// them: where the group is itself a card.
  var clipsRows: Bool {
    switch self {
    case .window: false
    case .card, .page, .sheet: true
    }
  }

  /// How far the group's title and footnote stand in from its sides: a little on a window, and elsewhere as far as
  /// its rows, so they start where the rows do.
  var titleInset: CGFloat {
    switch self {
    case .window: Spacing.xs
    case .card, .page, .sheet: rowInset.leading
    }
  }

  /// The room above and below a sentence that stands in a row's place, such as that a list is empty. None on a window
  /// and in the Mac's Settings, where a row's least height is its room; a page's sentence may run to several lines
  /// over a button.
  var noteInset: CGFloat {
    switch self {
    case .window, .card: 0
    case .page, .sheet: Spacing.l
    }
  }

  /// Where the lines between rows start and end: under the words, past the tile, which is `tile` wide; where the rows
  /// have no tile, where their words start.
  func separator(tile: CGFloat?) -> EdgeInsets {
    let past = tile.map { $0 + tileGap } ?? .zero
    return EdgeInsets(top: 0, leading: rowInset.leading + past, bottom: 0, trailing: rowInset.trailing)
  }

  /// A row's button: the control face on the window, a quiet wash elsewhere.
  var button: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .plain
    case .card, .page, .sheet: .quiet
    }
  }

  /// A permission's Allow…: plain on the window; elsewhere the one button in the accent, as the one thing that needs
  /// the person.
  var allow: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .plain
    case .card, .page, .sheet: .quietDefault
    }
  }

  /// A permission's Reopen: filled on the window, as Setup's one thing to do once asked; quiet elsewhere.
  var reopen: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .primary
    case .card, .page, .sheet: .quiet
    }
  }

  /// Whether its buttons are macOS's own push buttons, the one in the accent prominent, as in the Mac's Settings;
  /// elsewhere they are Echo's capsules of their kind (``FormButton``).
  var pushesButtons: Bool {
    self == .card
  }

  /// Whether On, where a permission is allowed, has its green tick before it: in the Mac's Settings it is the word
  /// alone, as System Settings says it.
  var ticksOn: Bool {
    self != .card
  }
}
