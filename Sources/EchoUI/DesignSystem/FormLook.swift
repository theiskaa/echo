import SwiftUI

/// How a group of rows is drawn: on a window's ground with square tiles, as Setup's, or on a card with round tiles and
/// quiet buttons, as Settings', in the main window's style.
/// A third stands on a page's ground, where the group is itself the card and a row is a finger's height, as on iOS's
/// pages. A fourth is a page's on a sheet that opens pages, as Settings' on iOS: its rows stand as close as a list's
/// on iOS, and their names are in running text.
enum FormLook {
  /// On the window's ground.
  case window
  /// On the card.
  case card
  /// On a page's ground.
  case page
  /// On the ground of a sheet's page.
  case sheet

  /// Between a row's tile, its words and its control.
  static let rowGap = Spacing.m
  /// What a row's tile grows by where text grows: the text style that grows least, so the tile grows beside its words
  /// without taking their room.
  static let tileGrowth = Font.TextStyle.largeTitle

  /// The group's ground.
  var ground: Color {
    switch self {
    case .window: Palette.group
    case .card: Palette.groupOnCard
    case .page, .sheet: Palette.listCard
    }
  }

  /// The shape of the tile before a row's name.
  var tileShape: Tile.Shape {
    switch self {
    case .window: .square
    case .card, .page, .sheet: .circle
    }
  }

  /// The tile's side.
  var tile: CGFloat {
    switch self {
    case .window: ControlLayout.tile
    case .card: 30
    case .page, .sheet: ControlLayout.tile
    }
  }

  /// A row's inset.
  var rowInset: EdgeInsets {
    switch self {
    case .window: EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: Spacing.l)
    case .card: EdgeInsets(top: 11, leading: Spacing.m, bottom: 11, trailing: 14)
    case .page: EdgeInsets(top: Spacing.m, leading: Spacing.l, bottom: Spacing.m, trailing: 14)
    case .sheet: EdgeInsets(top: 10, leading: Spacing.l, bottom: 10, trailing: Spacing.l)
    }
  }

  /// A row's least height.
  var rowHeight: CGFloat {
    switch self {
    case .window: ControlLayout.rowHeight
    case .card: 52
    case .page: 64
    case .sheet: 52
    }
  }

  /// A row's name in words: a name's type, or running text on a sheet's page, as a list's row on iOS has it.
  var name: Font {
    switch self {
    case .window, .card, .page: Typography.name
    case .sheet: Typography.body
    }
  }

  /// A row's detail.
  var detail: Font {
    switch self {
    case .window: Typography.caption
    case .card: Typography.cardDetail
    case .page, .sheet: Typography.caption
    }
  }

  /// Between a row's name and its detail.
  var detailGap: CGFloat {
    switch self {
    case .window: Typography.lineGap
    case .card, .page, .sheet: Spacing.xxs
    }
  }

  /// The group's title: a heading over a window's group, a quiet label over a card's and a page's.
  var title: Font {
    switch self {
    case .window: Typography.headline
    case .card, .page, .sheet: Typography.section
    }
  }

  /// The title's ink.
  var titleStyle: HierarchicalShapeStyle {
    switch self {
    case .window: .primary
    case .card, .page, .sheet: .secondary
    }
  }

  /// The title where headers are `prominence`: the look's own, or a heading in the label's ink where they stand out, as
  /// on Settings' pages on iOS.
  ///
  /// - Parameter prominence: How far headers stand out where the group is.
  /// - Returns: The title's font.
  func title(_ prominence: Prominence) -> Font {
    prominence == .increased ? Typography.headline : title
  }

  /// The title's ink where headers are `prominence`.
  ///
  /// - Parameter prominence: How far headers stand out where the group is.
  /// - Returns: The title's ink.
  func titleStyle(_ prominence: Prominence) -> HierarchicalShapeStyle {
    prominence == .increased ? .primary : titleStyle
  }

  /// Whether the rows are cut to the group's corners, so a row lit as it is pressed, as one that opens a page, follows
  /// them: on a page, where a row can open one.
  var clipsRows: Bool {
    switch self {
    case .window, .card: false
    case .page, .sheet: true
    }
  }

  /// How far the group's title and footnote stand in from its sides: a little on a window and a card, and as far as
  /// its rows on a page, so they start where the rows do.
  var titleInset: CGFloat {
    switch self {
    case .window, .card: Spacing.xs
    case .page, .sheet: rowInset.leading
    }
  }

  /// The room above and below a sentence that stands in a row's place, such as that a list is empty. None on a window
  /// and a card, where a row's least height is its room; a page's sentence may run to several lines over a button.
  var noteInset: CGFloat {
    switch self {
    case .window, .card: 0
    case .page, .sheet: Spacing.l
    }
  }

  /// Where the lines between rows start and end: under the words, past the tile, which is `tile` wide; where the rows
  /// have no tile, where their words start.
  func separator(tile: CGFloat?) -> EdgeInsets {
    let past = tile.map { $0 + Self.rowGap } ?? .zero
    return EdgeInsets(top: 0, leading: rowInset.leading + past, bottom: 0, trailing: rowInset.trailing)
  }

  /// A row's button: the control face on the window, a quiet wash on the card and on a page.
  var button: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .plain
    case .card, .page, .sheet: .quiet
    }
  }

  /// A permission's Allow…: plain on the window; on the card and on a page the one button in the accent's wash, as the
  /// one thing that needs the person.
  var allow: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .plain
    case .card, .page, .sheet: .quietDefault
    }
  }

  /// A permission's Reopen: filled on the window, as Setup's one thing to do once asked; quiet on the card and on a
  /// page.
  var reopen: CapsuleButtonStyle.Kind {
    switch self {
    case .window: .primary
    case .card, .page, .sheet: .quiet
    }
  }
}
