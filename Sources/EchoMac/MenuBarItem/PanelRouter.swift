import AppKit
import EchoUI

/// What the panel's buttons do, wherever they show: in the menu bar panel, and in the main window's sidebar under
/// this Mac.
struct PanelRouter {
  let echo: EchoController
  let checkUpdates: () -> Void
  /// Opens a Mac on the main window's card, by its row's address.
  let open: (String) -> Void
  /// Opens Settings, at a section if one is given.
  let openSettings: (SettingsSection?) -> Void
  /// Opens Setup.
  let openSetup: () -> Void
  /// Brings Echo's window forward, or Setup while it isn't done.
  let openEcho: () -> Void
  /// Opens Settings at Sharing, with the code an iPhone or iPad scans to pair.
  let openPairCode: () -> Void
  /// Does what a button in Settings does: a permission's Allow… and Reopen.
  let settings: (SettingsEvent) -> Void

  /// Does what `event` asks; closing is the panel's own, and does nothing here.
  ///
  /// - Parameter event: The button pressed.
  func handle(_ event: PanelEvent) {
    switch event {
    case .share(let on):
      echo.send(.share(on))
    case .stop:
      echo.send(.endSession)
    case .stopSound:
      echo.send(.stopSound)
    case .open(let id):
      open(id)
    case .openEcho:
      openEcho()
    case .checkUpdates:
      checkUpdates()
    case .pairCode:
      openPairCode()
    case .settings:
      openSettings(nil)
    case .showMacs:
      openSettings(.macs)
    case .openSetup:
      openSetup()
    case .allow(let id):
      settings(.allow(id))
    case .reopen:
      settings(.reopen)
    case .pairAgainSeen:
      echo.send(.pairAgainSeen)
    case .quit:
      NSApplication.shared.terminate(nil)
    case .close:
      break
    }
  }

  /// Whether the panel closes for `event`, as it does for whatever opens elsewhere.
  ///
  /// - Parameter event: The button pressed.
  /// - Returns: Whether the panel closes.
  static func closesPanel(_ event: PanelEvent) -> Bool {
    switch event {
    case .open, .openEcho, .checkUpdates, .pairCode, .settings, .showMacs, .openSetup, .allow, .reopen, .close:
      true
    case .share, .stop, .stopSound, .pairAgainSeen, .quit:
      false
    }
  }
}
