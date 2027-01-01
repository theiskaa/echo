import SwiftUI

extension Edge {
  /// The middle of the edge, for a gradient that starts or ends at it.
  var point: UnitPoint {
    switch self {
    case .top: .top
    case .leading: .leading
    case .bottom: .bottom
    case .trailing: .trailing
    }
  }

  /// The middle of the edge across from it.
  var farPoint: UnitPoint {
    UnitPoint(x: 1 - point.x, y: 1 - point.y)
  }
}
