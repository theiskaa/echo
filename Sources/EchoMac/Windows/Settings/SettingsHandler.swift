import AppKit
import EchoHost
import EchoUI

/// What Settings, the introduction, the banner and the main window's sidebar do with the person's choices: the app's,
/// and none of a window's own.
struct SettingsHandler {
  let echo: EchoController
  let preferences: Preferences
  let permissions: PermissionWatch
  let loginItem: LoginItemState
  let configuration: Configuration
  let guide: Later<GuideController>
  /// Records the control shortcut, in Settings.
  let shortcut: ShortcutRecorder
  /// Checks for a newer Echo.
  let checkForUpdates: () -> Void
  /// Opens a list in System Settings.
  let openList: (URL) -> Void

  /// Does what the person chose.
  ///
  /// - Parameters:
  ///   - event: The choice.
  ///   - origin: The window it came from, which the permission guide counts for and comes back to.
  func handle(_ event: SettingsEvent, from origin: GuideMark.Origin) {
    switch event {
    case .share(let on):
      echo.send(.share(on))
    case .newMacsControl(let on):
      preferences.newMacsControl = on
    case .allow(let id):
      guard let permission = Permission(rawValue: id) else {
        return
      }
      // The guide, never macOS's own prompt: the prompt lists Echo switched off, where dragging it in again may not
      // turn it on.
      guide.now.open(permission, from: origin)
    case .changePermission(let id):
      // Only macOS changes a permission, so its list opens there, with no guide: nothing is left to turn on.
      let permission = Permission(rawValue: id)
      if let list = permission?.settingsURL {
        openList(list)
      }
    case .openLocalNetwork:
      if let list = Permission.localNetworkURL {
        openList(list)
      }
    case .reopen:
      reopen()
    case .openAtLogin(let on):
      loginItem.set(on)
    case .openLoginItems:
      loginItem.openApproval()
    case .forget(let id):
      echo.send(.forget(id: id))
    case .forgetOpened(let id):
      echo.send(.forgetOpened(id: id))
    case .picture(let event):
      preferences.apply(event)
    case .checkForUpdates:
      checkForUpdates()
    case .checksForUpdates(let on):
      preferences.checksForUpdates = on
    case .statusColor(let color):
      preferences.statusColor = color
    case .startInControl(let on):
      preferences.startsInControl = on
    case .systemShortcuts(let on):
      preferences.systemShortcuts = on
    case .zoomToType(let on):
      preferences.zoomsToType = on
    case .recordShortcut:
      shortcut.toggle()
    case .resetShortcut:
      shortcut.reset()
    case .getTailscale:
      if let download = configuration.tailscaleDownload {
        NSWorkspace.shared.open(download)
      }
    case .openTailscale:
      NSWorkspace.shared.openApplication(at: configuration.tailscaleApp, configuration: NSWorkspace.OpenConfiguration())
    case .showInFinder:
      NSWorkspace.shared.activateFileViewerSelecting([configuration.app])
    case .choose, .back, .forward, .editThisMac, .editor, .showPairCode, .closePairCode, .answerScan,
      .letControl, .letHear, .letUnlock:
      // Settings' own, which its window answers and never hands on: the page it shows, the draft of this Mac's name and
      // icon, the sheet that pairs an iPhone or iPad, and Control, Sound and Unlock, whose press it reads.
      break
    }
  }

  /// Reopens Echo, so it sees Screen Recording turned on, or can share again: once, and not while an update closed it,
  /// as a second click, or another Reopen's, while Echo reopens would open a second copy.
  func reopen() {
    guard !echo.isClosed else {
      return
    }
    echo.beginReopen()
    Reopen.now(configuration.app) { [echo] in
      await echo.letGoForReopen()
    } failed: { [echo] in
      echo.reopenFailed()
    }
  }
}
