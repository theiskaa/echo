import EchoFront

/// The menu bar on iOS, from the visit and the keys.
nonisolated enum MobileMenuPresenter {
  /// The menu bar's state.
  ///
  /// - Parameters:
  ///   - viewer: The View menu's picture items, as the visit says they stand; nil with no visit to say.
  ///   - visit: The visit as it shows, if one does.
  ///   - keys: The control shortcut, its recording, and the remaps.
  /// - Returns: What the menu bar shows: the Mac's menu only while a visit is under way, not once it ended; Echo's own
  ///   items off while the keys go to the Mac or to the recorder, which would take their keys.
  static func state(viewer: ViewerMenuState?, visit: VisitShown?, keys: MobileKeysChoice = MobileKeysChoice())
    -> MobileMenuState
  {
    let quiet = viewer?.controlling == true || keys.recording
    let toggles = viewer?.canControl == true && !keys.recording
    let pictureOn = viewer?.connected == true && !quiet
    var state = MobileMenuState(
      viewer: viewer,
      mac: nil,
      shortcut: keys.shortcut,
      toggles: toggles,
      settingsOn: !quiet,
      statsOn: pictureOn,
      scaleOn: pictureOn
    )
    guard let visit, !visit.ended, let leave = visit.chrome.trailing else {
      return state
    }
    let chrome = visit.chrome
    state.mac = MobileMacMenu(
      name: chrome.name,
      displays: chrome.displays,
      shownDisplay: chrome.shownDisplay,
      switchApps: MobileMenuWords.switchApps(chrome.name),
      spotlight: MobileMenuWords.spotlight(chrome.name),
      quitApp: MobileMenuWords.quitApp(chrome.name),
      remapped: keys.remaps,
      sends: viewer?.controlling == true,
      leave: leave
    )
    return state
  }
}
