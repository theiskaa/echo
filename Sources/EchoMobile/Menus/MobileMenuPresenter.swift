import EchoFront
import EchoUI

/// The menu bar on iOS, from the visit and the keys.
nonisolated enum MobileMenuPresenter {
  /// The menu bar's state.
  ///
  /// - Parameters:
  ///   - viewer: The View menu's picture items, as the visit says they stand; nil with no visit to say.
  ///   - visit: The visit as it shows, if one does.
  ///   - keys: The control shortcut, its recording, the remaps, and when the keys row shows.
  ///   - keyboard: Show Keyboard or Hide Keyboard, while either applies (``WindowItems``).
  ///   - pointing: How fingers point on the visit's Mac, which Use Trackpad or Use Touch switches while controlling.
  ///   - covered: Whether something covers the picture, as Settings or the list of Macs, so nothing goes to the Mac.
  ///   - addsMac: Whether the sheet for adding a Mac can go up: neither it nor a picker is up.
  ///   - keysDown: The keys held down on the Mac from here, which Switch Apps and Spotlight would press again.
  ///   - introducing: Whether the introduction is over the window.
  ///   - isFullScreen: Whether the picture fills the glass.
  /// - Returns: What the menu bar shows: the Mac's menu, Show Keys, the keyboard's item and the way to point only while
  ///   a visit is under way, not once it ended, the Mac's items greyed out under the reason while they can't reach it;
  ///   Echo's own items without their keys while the keys go to the Mac, as they don't while something covers its
  ///   picture, and off while a shortcut is recorded; Add a Device and Show Keys also while the introduction is over
  ///   the window.
  static func state(
    viewer: ViewerMenuState?,
    visit: VisitShown?,
    keys: MobileKeysChoice = MobileKeysChoice(),
    keyboard: String? = nil,
    pointing: TouchMode?,
    covered: Bool = false,
    addsMac: Bool = false,
    keysDown: Set<UInt16> = [],
    introducing: Bool = false,
    isFullScreen: Bool = false
  ) -> MobileMenuState {
    let quiet = InputRoute.keysAreTheirs(visit?.chrome, covered: covered) || keys.recording
    let toggles = viewer?.canControl == true && !keys.recording
    let pictureOn = viewer?.connected == true && !keys.recording
    let makesShortcut = keys.recording || keys.shortcut != nil
    var state = MobileMenuState(
      viewer: viewer,
      mac: nil,
      shortcut: keys.keyboard.shortcut,
      toggles: toggles,
      settingsOn: !keys.recording,
      customizesKeys: !makesShortcut,
      addsMac: addsMac && !introducing && !makesShortcut,
      statsOn: pictureOn,
      scaleOn: pictureOn,
      showsKeys: !quiet
    )
    state.introducing = introducing
    state.keysTitle = keysTitle(keys)
    if viewer?.connected == true {
      state.fullScreen = isFullScreen ? ViewerWords.exitFullScreen : ViewerWords.fullScreen
    }
    guard let visit, !visit.ended, let leave = visit.chrome.trailing else {
      return state
    }
    state.keysOn = !introducing
    state.keyboardTitle = keyboard
    if viewer?.controlling == true, let pointing {
      state.pointing = Self.pointing(pointing)
    }
    let chrome = visit.chrome
    state.mac = MobileMacMenu(
      items: MacItemsPresenter.state(
        name: chrome.name,
        symbol: visit.icon.symbol,
        viewer: viewer,
        recording: keys.recording,
        covered: covered,
        keysDown: keysDown
      ),
      displays: chrome.displays,
      shownDisplay: chrome.shownDisplay,
      alwaysOpenItem: chrome.alwaysOpenItem,
      opensOnShown: chrome.opensOnShown,
      remapped: keys.keyboard.remaps,
      leave: leave
    )
    return state
  }

  /// How fingers point on the Mac, and the other way to.
  ///
  /// - Parameter mode: The way fingers point now.
  /// - Returns: The menu bar's item that switches it, and the bar's menu of the two.
  static func pointing(_ mode: TouchMode) -> PointingItemState {
    let isTrackpad =
      switch mode {
      case .touch: false
      case .trackpad: true
      }
    return PointingItemState(
      title: isTrackpad ? MobileMenuWords.useTouch : MobileMenuWords.useTrackpad,
      menu: MobileMenuWords.pointWith,
      trackpad: PointingItemState.Way(title: MobileMenuWords.trackpad, symbol: KeyRowSymbols.trackpadMode),
      touch: PointingItemState.Way(title: MobileMenuWords.touch, symbol: KeyRowSymbols.touchMode),
      isTrackpad: isTrackpad
    )
  }

  /// Show Keys, or Hide Keys while the person's choice shows the keys row: in the menu bar and in the bar's folded
  /// menu. Either changes Show Keys in Settings (``ShowKeys/toggled(helping:hardwareKeyboard:)``).
  ///
  /// - Parameter keys: When the row shows, as the person chose, and whether it helps now.
  /// - Returns: The item's title.
  static func keysTitle(_ keys: MobileKeysChoice) -> String {
    keys.showKeys.shows(helping: keys.rowHelps) ? MobileMenuWords.hideKeys : MobileMenuWords.showKeys
  }
}
