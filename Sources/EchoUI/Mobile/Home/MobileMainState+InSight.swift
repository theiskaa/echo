import SwiftUI

extension MobileMainState {
  /// Whether the visit is in sight with the whole window: its picture has the window and, in a window one column
  /// wide, its page is the one in front. With the list in front there, the list has its status bar.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether the visit is in sight.
  func visitInSight(oneColumn: Bool) -> Bool {
    isOnStage && (!oneColumn || front == .page)
  }

  /// Whether the home's list is in sight: the one in front in a window one column wide, and shown beside the page, or
  /// over a visit's picture, with room for both.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether the list is in sight.
  func listInSight(oneColumn: Bool) -> Bool {
    oneColumn ? front == .list : columns == .both
  }

  /// The row the list draws as chosen: the one whose page shows beside it while the window has room for both. One
  /// column wide, choosing a row pushes its page over the list, so, as in iOS's own lists, none is kept chosen: a row
  /// shows only that it is pressed while it is.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: The row; nil for none.
  func chosenRow(oneColumn: Bool) -> SidebarItem? {
    oneColumn ? nil : selected
  }

  /// Whether the person controls the Mac on the picture in sight, as the picture's chrome says.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether they do.
  func controlInSight(oneColumn: Bool) -> Bool {
    visitInSight(oneColumn: oneColumn) && picture?.chrome.mode == .controlling
  }

  /// The screen's edges whose system gestures wait for a second swipe, while the person controls the Mac in sight in
  /// a window that fills its screen: the top, as the Mac's menu bar is there, and the foot too while the room is a
  /// trackpad down to it, so a thumb low on it stays on it. With the keys row, the typed text's strip or a keyboard
  /// at the room's foot no trackpad is near the edge, and one swipe goes home as anywhere.
  ///
  /// - Parameters:
  ///   - oneColumn: Whether the window is one column wide.
  ///   - fillsScreen: Whether the window fills its screen.
  ///   - foot: How far up from the room's foot what stands there reaches (``PictureRoom/foot``).
  /// - Returns: The edges; none while watching, or in a window among others.
  func deferredEdges(oneColumn: Bool, fillsScreen: Bool, foot: CGFloat) -> Edge.Set {
    guard fillsScreen, controlInSight(oneColumn: oneColumn) else {
      return []
    }
    return picture?.trackpadRoom == true && foot == .zero ? [.top, .bottom] : .top
  }
}
