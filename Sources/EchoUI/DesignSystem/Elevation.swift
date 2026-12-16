import SwiftUI

/// How far a surface stands off the ground, drawn as a shadow. A SwiftUI shadow's radius spreads about twice as far as
/// the blur a design names with the same number, so each radius is half the blur it matches.
enum Elevation {
  /// A row's selection, raised off the sidebar's ground: 0 1 4, in light only.
  case selection
  /// The sidebar shown over the card: 0 14 28.
  case raised
  /// A picture that is a card on the page's ground: 0 6 20.
  case card
  /// Settings' sidebar floating over its pane: 0 4 14.
  case floating
  /// The open Mac's still on its page, just off the card: 0 2 12.
  case still

  var color: Color {
    switch self {
    case .selection: Palette.selectionShadow
    case .raised: Palette.raisedShadow
    case .card: Palette.cardShadow
    case .floating: Palette.settingsSidebarShadow
    case .still: Palette.stillShadow
    }
  }

  var radius: CGFloat {
    switch self {
    case .selection: 2
    case .raised: 14
    case .card: 10
    case .floating: 7
    case .still: 6
    }
  }

  var y: CGFloat {
    switch self {
    case .selection: 1
    case .raised: 14
    case .card: 6
    case .floating: 4
    case .still: 2
    }
  }
}
