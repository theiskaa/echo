import EchoFront
import EchoUI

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
  var shortcut = ControlShortcut.standard
  /// Whether Take Control applies: while control may be taken or given back, and no shortcut is being recorded, which
  /// may be this one.
  var toggles = false
  /// Whether Settings applies: not while the person records a shortcut.
  var settingsOn = false
  /// Whether Actions applies: as Settings, but not while a sheet or a card is over the window, as Actions would come up
  /// behind it, unseen, nor while it is open.
  var opensPalette = false
  /// Whether Customize Keys applies: as Settings, but not while the person makes a shortcut of their own, which going
  /// there would drop.
  var customizesKeys = false
  /// Whether Add a Device applies: not while its sheet is up already, a picker is, the introduction is over the window,
  /// or the person records a shortcut or makes one of their own.
  var addsMac = false
  /// What Open does: opens the Mac whose page is in front, or opens it again where its visit ended; nil, for greyed,
  /// with no such page, one whose Mac can't be opened, something over it, or a Mac open.
  var open: MainEvent?
  /// Whether Look Again applies: while what a look finds is in sight, with none under way and no page of the
  /// introduction in front.
  var looksAgain = false
  /// Whether the stats item applies: while a picture shows, and no shortcut is being recorded.
  var statsOn = false
  /// "Full Screen", or "Exit Full Screen" while the picture fills the glass, while a picture shows; nil otherwise.
  var fullScreen: String?
  /// Whether Fit, Actual Size and the zoom's items apply: as the stats item, with nothing over the window.
  var scaleOn = false
  /// Whether Echo's own items with keys, as Settings, Add a Device, the stats item, Fit and Actual Size, show their
  /// keys: not while the person controls the Mac, whose keys they would take, as ⌘, goes there, nor while a shortcut is
  /// being recorded. They stay a click away.
  var showsKeys = false
  /// "Show Keys", or "Hide Keys" while the person's choice shows the keys row.
  var keysTitle = MobileMenuWords.showKeys
  /// Whether Show Keys or Hide Keys applies: while a visit is under way, but on no page of the introduction, where no
  /// keys row can show. It has no key of its own, so it stays on while the keys go to the Mac.
  var keysOn = false
  /// "Show Keyboard", or "Hide Keyboard" while Echo's keyboard is up or comes back by itself, while a visit is under
  /// way and nothing else on the stage brings the keyboard up or puts it away; nil otherwise.
  var keyboardTitle: String?
  /// Use Trackpad while fingers point by touch, or Use Touch while they move a pointer, for the visit's Mac, while the
  /// person controls it; nil otherwise.
  var pointing: PointingItemState?
  /// Whether the introduction is over the window, so Gestures, which would open under it, doesn't apply.
  var introducing = false
}
