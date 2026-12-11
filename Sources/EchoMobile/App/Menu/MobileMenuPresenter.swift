import EchoFront

/// The menu bar on iOS, from the visit and the keys.
nonisolated enum MobileMenuPresenter {
  /// The menu bar's state.
  ///
  /// - Parameters:
  ///   - viewer: The View menu's picture items, as the visit says they stand; nil with no visit to say.
  ///   - visit: The visit as it shows, if one does.
  ///   - keys: The control shortcut, its recording, the remaps, and when the keys row shows.
  /// - Returns: What the menu bar shows: the Mac's menu and Show Keys only while a visit is under way, not once it
  ///   ended; Echo's own items without their keys while the keys go to the Mac, and off while a shortcut is recorded.
  static func state(viewer: ViewerMenuState?, visit: VisitShown?, keys: MobileKeysChoice = MobileKeysChoice())
    -> MobileMenuState
  {
    let quiet = viewer?.controlling == true || keys.recording
    let toggles = viewer?.canControl == true && !keys.recording
    let pictureOn = viewer?.connected == true && !keys.recording
    var state = MobileMenuState(
      viewer: viewer,
      mac: nil,
      shortcut: keys.keyboard.shortcut,
      toggles: toggles,
      settingsOn: !keys.recording,
      statsOn: pictureOn,
      scaleOn: pictureOn,
      showsKeys: !quiet
    )
    state.keysTitle = keysTitle(keys.showKeys)
    guard let visit, !visit.ended, let leave = visit.chrome.trailing else {
      return state
    }
    state.keysOn = true
    let chrome = visit.chrome
    state.mac = MobileMacMenu(
      name: chrome.name,
      displays: chrome.displays,
      shownDisplay: chrome.shownDisplay,
      switchApps: MobileMenuWords.switchApps(chrome.name),
      spotlight: MobileMenuWords.spotlight(chrome.name),
      quitApp: MobileMenuWords.quitApp(chrome.name),
      remapped: keys.keyboard.remaps,
      sends: viewer?.controlling == true,
      leave: leave
    )
    return state
  }

  /// Show Keys, or Hide Keys while the person asked for the keys row with Always: in the menu bar and in the bar's
  /// folded menu. Either changes Show Keys in Settings (``ShowKeys/toggled``).
  ///
  /// - Parameter showKeys: When the row shows, as the person chose.
  /// - Returns: The item's title.
  static func keysTitle(_ showKeys: ShowKeys) -> String {
    showKeys == .always ? MobileMenuWords.hideKeys : MobileMenuWords.showKeys
  }
}
