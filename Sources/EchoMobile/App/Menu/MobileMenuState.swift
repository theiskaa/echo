import EchoFront

/// What the menu bar shows on iOS: the View menu's picture items with Take Control, the visited Mac's own menu while a
/// visit is open, and which items apply now, as the presenter says, Echo's own stepping aside while the keys go to the
/// Mac.
nonisolated struct MobileMenuState: Equatable {
  /// Which of the View menu's picture items apply now, and which are on, as the Mac's View menu has them; nil, for
  /// none, where this device's key couldn't be read.
  var viewer: ViewerMenuState?
  /// The Mac's own menu, named for it, while a visit is open; nil otherwise.
  var mac: MobileMacMenu?
  /// The control shortcut, Take Control's key.
  var shortcut = ControlShortcut.mobileStandard
  /// Whether Take Control applies: while control may be taken or given back, and no shortcut is being recorded, which
  /// may be this one.
  var toggles = false
  /// Whether Settings applies: not while the person records a shortcut.
  var settingsOn = false
  /// Whether the stats item applies: while a picture shows, and no shortcut is being recorded.
  var statsOn = false
  /// Whether Fit and Actual Size apply: as the stats item.
  var scaleOn = false
  /// Whether Echo's own items with keys, Settings, the stats item, Fit and Actual Size, show their keys: not while the
  /// person controls the Mac, whose keys they would take, as ⌘, goes there, nor while a shortcut is being recorded.
  /// They stay a click away.
  var showsKeys = false
  /// "Show Keys", or "Hide Keys" while the person asked for the keys row.
  var keysTitle = MobileMenuWords.showKeys
  /// Whether Show Keys or Hide Keys applies: while a visit is under way. It has no key of its own, so it stays on
  /// while the keys go to the Mac.
  var keysOn = false
}
