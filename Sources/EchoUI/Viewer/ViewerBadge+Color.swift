import SwiftUI

extension ViewerBadge.Tone {
  /// The badge's fill.
  var fill: Color {
    switch self {
    case .ended: Colors.badge
    case .waiting: Colors.waiting
    case .ready: Colors.live
    }
  }

  /// The badge's symbol, chosen to read on its fill.
  var ink: Color {
    switch self {
    case .waiting: Colors.onWaiting
    case .ended, .ready: Colors.onAccent
    }
  }
}
