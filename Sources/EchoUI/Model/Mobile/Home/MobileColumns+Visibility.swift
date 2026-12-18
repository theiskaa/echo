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
    self = Self.isExactly(visibility, .detailOnly) ? .page : .both
  }

  // Whether the two are one in all they hold, not only in which columns show, which is all `==` compares: on iOS the
  // split view's `.automatic` shows the page alone until the system lays the columns out, so it is `== .detailOnly`.
  // Each is written out with its keys sorted, as two encodings of one value are then the same bytes.
  private static func isExactly(_ visibility: NavigationSplitViewVisibility, _ other: NavigationSplitViewVisibility)
    -> Bool
  {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    do {
      return try encoder.encode(visibility) == encoder.encode(other)
    } catch {
      return visibility == other
    }
  }
}
