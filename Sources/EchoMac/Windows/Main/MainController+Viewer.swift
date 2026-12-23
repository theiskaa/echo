import EchoUI

/// A visit's commands, from the window and from the main menu alike: one way in, each origin keeping what goes with it.
extension MainController {
  /// Gives the visit a command, as its origin gives it.
  ///
  /// - Parameters:
  ///   - event: The command.
  ///   - origin: Where it was given.
  func handle(_ event: ViewerEvent, from origin: ViewerOrigin) {
    switch origin {
    case .window:
      let leaves = session.leavesFullScreen(on: event, onStage: onStage)
      echo.viewer?.visit.send(event)
      if leaves {
        toggleFullScreen()
      }
    case .menu:
      fromMenu(event)
    }
    // Stats, shown or hidden here, is Show stats in Settings too.
    if event == .toggleStats, let shown = visit?.chrome.showsStats {
      preferences.showStats = shown
    }
  }

  // The menu's Take Control, Stats and scale act on the visit directly; anything else is sent to it.
  private func fromMenu(_ event: ViewerEvent) {
    let visit = echo.viewer?.visit
    switch event {
    case .toggleControl:
      visit?.toggleControl()
    case .toggleStats:
      visit?.toggleStats()
    case .scale(let scale):
      visit?.show(scale: scale)
    default:
      visit?.send(event)
    }
  }
}
