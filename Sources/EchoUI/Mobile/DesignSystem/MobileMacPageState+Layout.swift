import SwiftUI

extension MobileMacPageState {
  /// Whether the page stands the Mac beside everything else about it, the steps, how to reach it away from home, its
  /// facts and the rows that rename and forget it, or this device's name until it first pairs, rather than over them:
  /// in a low room at least ``HomeLayout/emptyWideRoom`` wide, as on a phone held sideways and never beside the list,
  /// where one under the other leaves them out of sight; only where the page has any of those, as a Mac that only
  /// opens keeps its page's middle; and never where text is at an accessibility size, which half the room's width
  /// would break in every row. Pure.
  ///
  /// - Parameters:
  ///   - lowRoom: Whether the room is low, as a phone's held sideways is.
  ///   - width: The room's width.
  ///   - largeText: Whether text is at an accessibility size.
  /// - Returns: Whether they stand beside each other.
  func standsBeside(lowRoom: Bool, width: CGFloat, largeText: Bool) -> Bool {
    let hasMore = !steps.isEmpty || opensBesideName || away != nil || facts != nil || links != nil
    return lowRoom && width >= HomeLayout.emptyWideRoom && !largeText && hasMore
  }

  /// Whether the button that opens the Mac stands with this device's name, which it sends, where the two stand beside
  /// the Mac, and not under the Mac itself.
  var opensBesideName: Bool {
    naming != nil && otherKey == nil
  }
}
