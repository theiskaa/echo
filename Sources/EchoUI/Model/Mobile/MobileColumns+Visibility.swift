import SwiftUI

extension MobileColumns {
  /// What the split view makes visible for it.
  var visibility: NavigationSplitViewVisibility {
    switch self {
    case .both: .all
    case .page: .detailOnly
    }
  }

  /// What the split view shows of the two, as its sidebar button or the system itself left it.
  ///
  /// - Parameter visibility: What the split view makes visible.
  init(_ visibility: NavigationSplitViewVisibility) {
    self = visibility == .detailOnly ? .page : .both
  }
}
