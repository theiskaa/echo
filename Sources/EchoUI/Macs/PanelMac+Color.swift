import SwiftUI

extension PanelMac.Dot {
  /// The dot's colour, as the palette colours its meaning.
  var color: Color {
    switch self {
    case .live: Colors.live
    case .caution: Colors.waiting
    case .open: Colors.acting
    }
  }
}
