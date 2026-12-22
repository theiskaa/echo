/// What the person does in Setup or Settings.
public enum SettingsEvent: Equatable, Sendable {
  /// Turns Settings to a section.
  case choose(SettingsSection)
  /// Hides or shows Settings' sidebar.
  case toggleSidebar
  /// What is typed in the search at the top of Settings' sidebar.
  case search(String)
  /// Turns Settings to the section above the one shown in the sidebar, where there is one.
  case previous
  /// Turns Settings to the section below the one shown in the sidebar, where there is one.
  case next
  /// Turns Share this Mac on or off.
  case share(Bool)
  /// Whether a new Mac may control this one, as the prompt starts.
  case newMacsControl(Bool)
  /// Opens the guide to allow a permission, by its row's id.
  case allow(String)
  /// Reopens Echo, so it sees a permission turned on, or can share again.
  case reopen
  /// Turns Open at Login on or off.
  case openAtLogin(Bool)
  /// A remembered Mac may no longer open this one without asking, by its row's id.
  case forget(String)
  /// This Mac no longer opens a Mac as paired, by its row's id.
  case forgetOpened(String)
  /// Whether a remembered Mac may hear this one, by its row's id.
  case letHear(String, Bool)
  /// Whether a remembered Mac may unlock this one from its lock screen, by its row's id.
  case letUnlock(String, Bool)
  /// A switch of how a Mac's picture shows turned on or off.
  case picture(PictureEvent)
  /// Turns checking for updates by itself on or off.
  case checksForUpdates(Bool)
  /// Whether system shortcuts, such as ⌘Space, go to the other Mac while controlling.
  case systemShortcuts(Bool)
  /// Whether typing at Fit into text too small to read zooms the other Mac in about where the person types.
  case zoomToType(Bool)
  /// Starts recording the control shortcut, or stops.
  case recordShortcut
  /// Gives the control shortcut back to ⌘Esc.
  case resetShortcut
  /// Opens Tailscale's download page.
  case getTailscale
  /// Opens the Tailscale app, where the person signs in.
  case openTailscale
  /// Shows Echo in Finder, so it can be moved to Applications.
  case showInFinder
  /// Opens Login Items in System Settings, where Open at login waits for approval.
  case openLoginItems
  /// Shows the code an iPhone or iPad scans to pair, on its sheet, or a new one after it stopped.
  case showPairCode
  /// Closes that sheet, which ends its codes.
  case closePairCode
  /// Allows the device that scanned the code.
  case allowScan
  /// Whether the device that scanned the code may hear this Mac, once allowed.
  case hearScan(Bool)
  /// Whether the device that scanned the code may unlock this Mac from its lock screen, once allowed.
  case unlockScan(Bool)
  /// Doesn't allow it.
  case denyScan
  /// Opens the editor of this Mac's name and icon.
  case editThisMac
  /// Something the person does in that editor.
  case editor(MacEditorEvent)
}
