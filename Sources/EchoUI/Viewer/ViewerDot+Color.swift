import SwiftUI

extension ViewerDot {
  /// The dot's colour, as ``Colors`` colours its meaning.
  var color: Color {
    color(status: .system)
  }

  /// The dot's colour, a Mac in use in the status colour.
  func color(status: StatusColor) -> Color {
    switch self {
    case .live: Colors.live
    case .acting: status.fill
    case .waiting: Colors.waiting
    case .resting: Colors.resting
    }
  }
}
