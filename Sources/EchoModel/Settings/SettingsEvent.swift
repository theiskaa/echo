/// What the person does in Settings, and in its rows where the introduction shows them.
public enum SettingsEvent: Equatable, Sendable {
  /// Turns Settings to a section.
  case choose(SettingsSection)
  /// Goes back to the page seen before this one, or forward to the one Back left.
  case back
  case forward
  /// Turns Share this Mac on or off.
  case share(Bool)
  /// Whether a new Mac may control this one, as the prompt starts.
  case newMacsControl(Bool)
  /// Opens the guide to allow a permission, by its row's id.
  case allow(String)
  /// Opens a permission's list in System Settings, where it is switched off and on, by its row's id.
  case changePermission(String)
  /// Opens Local Network's list in System Settings, where the person turns it on for Echo.
  case openLocalNetwork
  /// Reopens Echo, so it sees a permission turned on, or can share again.
  case reopen
  /// Turns Open at Login on or off.
  case openAtLogin(Bool)
  /// A remembered Mac may no longer open this one without asking, by its row's id.
  case forget(String)
  /// This Mac no longer opens a Mac as paired, by its row's id.
  case forgetOpened(String)
  /// Whether a remembered Mac may control this one, or only watch it, by its row's id.
  case letControl(String, Bool)
  /// Whether a remembered Mac may hear this one, by its row's id.
  case letHear(String, Bool)
  /// Whether a remembered Mac may unlock this one from its lock screen, by its row's id.
  case letUnlock(String, Bool)
  /// A switch of how a Mac's picture shows turned on or off.
  case picture(PictureEvent)
  /// Checks for an update now.
  case checkForUpdates
  /// Turns checking for updates by itself on or off.
  case checksForUpdates(Bool)
  /// Chooses the status colour.
  case statusColor(StatusColor)
  /// Whether a Mac opened is controlled from its first picture, where it allows that, rather than watched.
  case startInControl(Bool)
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
  /// Something the person does with that sheet's question whether to allow the device that scanned the code.
  case answerScan(ApprovalEvent)
  /// Opens the editor of this Mac's name and icon.
  case editThisMac
  /// Something the person does in that editor.
  case editor(MacEditorEvent)
}
