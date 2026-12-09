import SwiftUI

extension MobileFront {
  /// The split view's column it is, which the split view shows alone while it is one column wide.
  var column: NavigationSplitViewColumn {
    switch self {
    case .list: .sidebar
    case .page: .detail
    }
  }
}
