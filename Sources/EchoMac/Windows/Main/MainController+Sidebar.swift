import EchoUI

/// The sidebar's toggle, from the button, the View menu and ⌃⌘S.
extension MainController {
  /// Whether the sidebar shows now, beside the card or over it, which the View menu's item says.
  var sidebarShown: Bool {
    session.sidebar.mode(onStage: onStage) == .shown || session.sidebar.overlayShown(onStage: onStage)
  }

  /// Puts away the sidebar shown over the card; shows it there while it can't stand beside the card; else hides or
  /// shows it, which the next launch remembers.
  func toggleSidebar() {
    let fit = session.sidebar.toggled(onStage: onStage)
    if fit.hidden != session.sidebar.hidden {
      preferences.sidebarHidden = fit.hidden
    }
    session.sidebar = fit
  }

  /// Hears a click before the window's content does. A double-click on a Mac in the sidebar over the card finds its row
  /// gone at the second click, as the first chose the Mac and put the sidebar away: it is pressed from here.
  ///
  /// - Parameter count: Which click in a row it is.
  /// - Returns: Whether it was that second click, which what the sidebar uncovered never gets.
  func clicked(count: Int) -> Bool {
    defer { clickedOverCard = nil }
    guard count == 2, let row = clickedOverCard else {
      return false
    }
    send(.press(row: row))
    return true
  }
}
