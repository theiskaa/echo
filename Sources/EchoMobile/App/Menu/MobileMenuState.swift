import EchoFront

/// What the menu bar shows on iOS: the View menu's picture items with Take Control, the visited Mac's own menu while a
/// visit is open, and whether Echo's own items step aside, as while the keys go to the Mac.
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
  /// Whether Echo's own items are off, as while the person controls the Mac, whose keys they would take, or records a
  /// shortcut in Settings. Take Control, and the Mac's items that send it keys, stay on.
  var quiet = false
}
