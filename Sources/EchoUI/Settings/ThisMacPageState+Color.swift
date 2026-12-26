import SwiftUI

extension ThisMacPageState.Standing {
  /// The dot before where this Mac stands: green shared, quiet not shared, orange while something is wrong.
  var color: Color {
    switch self {
    case .shared: Colors.live
    case .notShared: Colors.resting
    case .problem: Colors.waiting
    }
  }
}
