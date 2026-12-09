import EchoFront

/// What the menu bar shows on iOS: the View menu's picture items, and the visited Mac's own menu while a visit is
/// open.
nonisolated struct MobileMenuState: Equatable {
  /// Which of the View menu's picture items apply now, and which are on, as the Mac's View menu has them; nil, for
  /// none, where this device's key couldn't be read.
  var viewer: ViewerMenuState?
  /// The Mac's own menu, named for it, while a visit is open; nil otherwise.
  var mac: MobileMacMenu?
}
