import SwiftUI

extension ViewerDot {
  /// The dot's colour, as the palette colours its meaning.
  var color: Color {
    switch self {
    case .live: Colors.live
    case .acting: Colors.acting
    case .waiting: Colors.waiting
    case .resting: Colors.resting
    }
  }
}
