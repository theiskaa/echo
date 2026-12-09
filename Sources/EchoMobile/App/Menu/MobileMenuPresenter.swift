import EchoFront

/// The menu bar on iOS, from the visit.
nonisolated enum MobileMenuPresenter {
  /// The menu bar's state.
  ///
  /// - Parameters:
  ///   - viewer: The View menu's picture items, as the visit says they stand; nil with no visit to say.
  ///   - visit: The visit as it shows, if one does.
  /// - Returns: What the menu bar shows: the Mac's menu only while a visit is under way, not once it ended.
  static func state(viewer: ViewerMenuState?, visit: VisitShown?) -> MobileMenuState {
    guard let visit, !visit.ended, let leave = visit.chrome.trailing else {
      return MobileMenuState(viewer: viewer, mac: nil)
    }
    let chrome = visit.chrome
    let mac = MobileMacMenu(
      name: chrome.name,
      displays: chrome.displays,
      shownDisplay: chrome.shownDisplay,
      leave: leave
    )
    return MobileMenuState(viewer: viewer, mac: mac)
  }
}
