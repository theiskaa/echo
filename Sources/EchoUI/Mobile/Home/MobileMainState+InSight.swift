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

  /// Whether a visit under way has the page in sight, with a picture or before its first one: from connecting on, so
  /// what gives way to a visit has gone by the time its picture and its controls come.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether it has.
  func visitPageInSight(oneColumn: Bool) -> Bool {
    (isOnStage || bar?.leave != nil) && (!oneColumn || front == .page)
  }

  /// Whether the bar says which Mac the visit is to and where it stands: not while it connects, as the page says both
  /// in full right under it, and the bar's room may be a Duo's clock's until the page stands.
  var barNamesMac: Bool {
    guard case .connecting = stage else {
      return true
    }
    return false
  }

  /// Whether the home's list is in sight: the one in front in a window one column wide, and shown beside the page, or
  /// over a visit's picture, with room for both. Never under the introduction, nor until the Macs this device knows are
  /// read, as the introduction may come over it then.
  ///
  /// - Parameters:
  ///   - oneColumn: Whether the window is one column wide.
  ///   - shown: The columns it shows with room for both (``columnsShown(noteTakesWindow:listOverNote:)``).
  /// - Returns: Whether the list is in sight.
  func listInSight(oneColumn: Bool, columns shown: MobileColumns) -> Bool {
    guard introduction == nil, stage != .ground else {
      return false
    }
    return oneColumn ? front == .list : shown == .both
  }

  /// Whether a visit's note, connecting or a message, takes the whole window, the list put away: with room for both in
  /// a window as low as a phone held sideways, where beside the list a note has no room for what is under its words;
  /// and only while its page is the one in front, so turning the phone brings no page back that the person left. A
  /// visit that has had its picture has the window already (``MobileMainState/isOnStage``), and ``columns`` says so.
  ///
  /// - Parameters:
  ///   - oneColumn: Whether the window is one column wide.
  ///   - lowRoom: Whether the window is as low as a phone held sideways.
  /// - Returns: Whether it does.
  func noteTakesWindow(oneColumn: Bool, lowRoom: Bool) -> Bool {
    lowRoom && !oneColumn && front == .page && !isOnStage && bar != nil && stage.note != nil
  }

  /// The columns the window shows with room for both: as the person has them, but for a note that takes the window,
  /// which stands alone until they bring the list back over it.
  ///
  /// - Parameters:
  ///   - noteTakesWindow: Whether a note takes the window (``noteTakesWindow(oneColumn:lowRoom:)``).
  ///   - listOverNote: Whether the person brought the list back over it.
  /// - Returns: The columns.
  func columnsShown(noteTakesWindow: Bool, listOverNote: Bool) -> MobileColumns {
    guard noteTakesWindow else {
      return columns
    }
    return listOverNote ? .both : .page
  }

  /// Whether the page has the home to go back to: every page but the one that says why Echo can't start, which no visit
  /// put there and behind which the home has nothing to say. None has while the introduction is over it: UIKit's own ⌘[
  /// goes back wherever a page has a back button, though nobody sees it, and would leave a Mac that is pairing.
  var hasHomeBehind: Bool {
    guard introduction == nil else {
      return false
    }
    if case .message = stage {
      return bar != nil
    }
    return true
  }

  /// Whether the page beside the list welcomes the first Mac: with no Mac known, in a window with room for both.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether the page does, rather than the list.
  func pageWelcomes(oneColumn: Bool) -> Bool {
    stage == .welcome && !oneColumn
  }

  /// The home as the list draws it: whole one column wide, and as it stands beside the page
  /// (``HomeState/beside(_:adding:)``) with room for both.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: The home.
  func listHome(oneColumn: Bool) -> HomeState {
    oneColumn ? home : home.beside(stage, adding: selected == .add)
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
  /// at the room's foot no trackpad is near the edge, and one swipe goes home as anywhere. In full screen the foot
  /// waits too, as the Mac's Dock is there.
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
    return (fullScreen != nil || picture?.trackpadRoom == true) && foot == .zero ? [.top, .bottom] : .top
  }
}
