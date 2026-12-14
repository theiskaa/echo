import EchoUI

/// The menu named for the visited Mac, on a Mac and on iOS alike: Switch Apps, Spotlight and the Mac's commands this
/// device keeps or may keep for itself, each sent with its own keys alone, so every one is a click away in every mode;
/// greyed out under the reason while they can't reach the Mac. Pure.
package enum MacItemsPresenter {
  /// The Mac's commands the menu lists after Switch Apps and Spotlight, in order: Find and ⌘B, which iPadOS may keep,
  /// the window's and the app's own, and the screenshot toolbar, as ⇧⌘5 takes this device's own screenshot here.
  package static let commands: [MacCommand] = [
    .find, .commandB, .closeWindow, .minimize, .hideApp, .quitApp, .screenshotToolbar,
  ]

  /// The menu's items.
  ///
  /// - Parameters:
  ///   - name: The Mac's name, the menu's title.
  ///   - symbol: The symbol of the Mac's icon.
  ///   - viewer: The visit as the View menu has it; nil with none to say.
  ///   - recording: Whether Settings records a shortcut, when no key goes anywhere.
  /// - Returns: The items, which apply only while they reach the Mac.
  package static func state(name: String, symbol: String, viewer: ViewerMenuState?, recording: Bool) -> MacItemsState {
    let reason = reason(viewer, recording: recording)
    return MacItemsState(
      name: name,
      symbol: symbol,
      switchApps: MacMenuWords.switchApps,
      spotlight: MacMenuWords.spotlight,
      commands: commands.map { MacItemsState.Command(command: $0, title: MacMenuWords.command($0)) },
      sends: reason == nil,
      reason: reason
    )
  }

  /// Why the Mac's items don't apply now.
  ///
  /// - Parameters:
  ///   - viewer: The visit as the View menu has it; nil with none to say.
  ///   - recording: Whether Settings records a shortcut.
  /// - Returns: The reason; nil while they reach the Mac.
  package static func reason(_ viewer: ViewerMenuState?, recording: Bool) -> String? {
    if recording {
      return MacMenuWords.recording
    }
    guard let viewer, !viewer.sends else {
      return viewer == nil ? MacMenuWords.watching : nil
    }
    if viewer.controlling || !viewer.connected {
      return MacMenuWords.paused
    }
    return viewer.canControl ? MacMenuWords.watching : MacMenuWords.watchOnly
  }
}
