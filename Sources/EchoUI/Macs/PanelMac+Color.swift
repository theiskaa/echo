import SwiftUI

extension PanelMac.Dot {
  /// The dot's colour, as ``Colors`` colours its meaning.
  var color: Color {
    color(status: .system)
  }

  /// The dot's colour, a Mac in use in the status colour.
  func color(status: StatusColor) -> Color {
    switch self {
    case .live: Colors.live
    case .caution: Colors.waiting
    case .open: status.fill
    }
  }
}
