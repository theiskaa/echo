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
  /// A group on the Mac's Settings' ground: 0 0.5 1.5, in light only.
  case group
  /// A panel of its own in Settings: a group's on the Mac, none on iOS.
  case panel

  var color: Color {
    switch self {
    case .selection: Palette.selectionShadow
    case .raised: Palette.raisedShadow
    case .card: Palette.cardShadow
    case .group: Palette.settingsGroupShadow
    case .panel: Palette.panelShadow
    }
  }

  var radius: CGFloat {
    switch self {
    case .selection: 2
    case .raised: 14
    case .card: 10
    case .group, .panel: 0.75
    }
  }

  var y: CGFloat {
    switch self {
    case .selection: 1
    case .raised: 14
    case .card: 6
    case .group, .panel: 0.5
    }
  }
}
