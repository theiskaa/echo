import SwiftUI

/// How a group of rows is drawn: on the main window's card on the Mac, a sheet's icons and labels at the Mac's sizes.
/// Another is the Mac's Settings', whose rows are words with no icon, on a ground with no edge. Another stands on a
/// page's ground with round tiles, where the group is itself the card and a row is a finger's height, as on iOS's
/// pages. Another is a page's on a sheet that opens pages, as Settings' on iOS: its rows stand as close as a list's on
/// iOS, with settings' icons, and their names are in running text.
enum FormLook {
  /// On the main window's card, on the Mac.
  case card
  /// In the Mac's Settings.
  case settings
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
    case .settings: Colors.settingsGroup
    case .page, .sheet: Colors.listCard
    }
  }

  /// The group's corner.
  var corner: CGFloat {
    switch self {
    case .card, .page, .sheet: Radius.group
    case .settings: SettingsLayout.groupRadius
    }
  }

  /// The group's hairline; none in the Mac's Settings, where its ground alone sets it apart, unless the person asked
  /// macOS for more contrast.
  func stroke(_ contrast: ColorSchemeContrast) -> Color {
    switch self {
    case .card, .page, .sheet: Colors.groupStroke
    case .settings: contrast == .increased ? Colors.secondaryLabel : .clear
    }
  }

  /// Between a row's tile, its words and its control: a little closer on the Mac.
  var tileGap: CGFloat {
    switch self {
    case .page, .sheet: Self.rowGap
    case .card: SettingsLayout.cardRowGap
    case .settings: SettingsLayout.rowGap
    }
  }

  /// Whether a setting's tile before a row's name is an icon in its colour, and a device's a circle of its own size.
  var hasIcons: Bool {
    switch self {
    case .card, .sheet: true
    case .settings, .page: false
    }
  }

  /// The tile's side: a setting's icon is 20 on the main window's card, and on iOS's sheet as large as a section's.
  var tile: CGFloat {
    switch self {
    case .page: ControlLayout.tile
    case .card, .settings: SettingsLayout.cardRowTile
    case .sheet: IconLayout.icon
    }
  }

  /// A Mac's tile in a row: a little larger than a setting's icon on the Mac, as large as the home's rows
  /// have it on a page, and as large as the look's own tile elsewhere.
  var deviceTile: CGFloat {
    switch self {
    case .sheet: tile
    case .card: SettingsLayout.cardDeviceTile
    case .settings: SettingsLayout.deviceTile
    case .page: HomeLayout.tile
    }
  }

  /// The corner and the symbol's size of a Mac's tile where it is a square of its own, as the home's rows on iOS draw
  /// a Mac, so a Mac looks the same on every page; nil where a Mac's tile is the look's.
  var deviceSquare: (corner: CGFloat, icon: CGFloat)? {
    switch self {
    case .card, .settings, .sheet: nil
    case .page: (HomeLayout.tileCorner, HomeLayout.tileIcon)
    }
  }

  /// A row's inset.
  var rowInset: EdgeInsets {
    switch self {
    case .card: SettingsLayout.cardRowInset
    case .settings: SettingsLayout.rowInset
    case .page:
      EdgeInsets(
        top: Spacing.m,
        leading: Spacing.l,
        bottom: Spacing.m,
        trailing: Platform.pick(mac: 14, mobile: Spacing.l)
      )
    case .sheet: EdgeInsets(top: 10, leading: Spacing.l, bottom: 10, trailing: Spacing.l)
    }
  }

  /// A row's least height.
  var rowHeight: CGFloat {
    switch self {
    case .card: SettingsLayout.cardRowHeight
    case .settings: SettingsLayout.rowHeight
    case .page: 64
    case .sheet: 52
    }
  }

  /// A row's name in words: a name's type, running text on a sheet's page, as a list's row on iOS has it, or a
  /// form's regular type on the Mac.
  var name: Font {
    switch self {
    case .page: Typography.name
    case .card: Typography.settingName
    case .settings: Typography.settingsRow
    case .sheet: Typography.body
    }
  }

  /// A row's detail.
  var detail: Font {
    switch self {
    case .card, .page, .sheet: Typography.caption
    case .settings: Typography.settingsDetail
    }
  }

  /// Between a row's name and its detail.
  var detailGap: CGFloat {
    switch self {
    case .card: Typography.lineGap
    case .settings, .page, .sheet: Spacing.xxs
    }
  }

  /// The group's title.
  var title: Font {
    switch self {
    case .card: Typography.groupLabel
    case .settings: Typography.settingsGroup
    case .page, .sheet: Typography.section
    }
  }

  /// Between the title and the group, and between the group and its footnote.
  var titleGap: CGFloat {
    switch self {
    case .card, .page, .sheet: Spacing.s
    case .settings: SettingsLayout.titleGap
    }
  }

  /// The title's ink: the label's colour on the Mac, quiet on iOS.
  var titleStyle: Color {
    switch self {
    case .card, .settings: Colors.label
    case .page, .sheet: Colors.secondaryLabel
    }
  }

  /// How far the group's title and footnote stand in from its sides: as far as its rows, so they start where the rows
  /// do.
  var titleInset: CGFloat {
    rowInset.leading
  }

  /// Where the lines between rows start and end: under the words, past the tile, which is `tile` wide; where the rows
  /// have no tile, where their words start.
  func separator(tile: CGFloat?) -> EdgeInsets {
    let past = tile.map { $0 + tileGap } ?? .zero
    return EdgeInsets(top: 0, leading: rowInset.leading + past, bottom: 0, trailing: rowInset.trailing)
  }
}
