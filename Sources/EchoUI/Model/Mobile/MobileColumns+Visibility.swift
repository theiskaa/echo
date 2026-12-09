import SwiftUI

extension MobileColumns {
  /// What the split view makes visible for it.
  var visibility: NavigationSplitViewVisibility {
    switch self {
    case .both: .all
    case .page: .detailOnly
    }
  }

  /// What the split view shows of the two, as its sidebar button or the system itself left it; nil in a window one
  /// column wide, where the split view shows one of the two whatever its columns are, so what it says of them there
  /// says nothing of the list.
  ///
  /// - Parameters:
  ///   - visibility: What the split view makes visible.
  ///   - oneColumn: Whether the window is one column wide.
  init?(_ visibility: NavigationSplitViewVisibility, oneColumn: Bool) {
    guard !oneColumn else {
      return nil
    }
    self = visibility == .detailOnly ? .page : .both
  }
}
