/// What the window adds after a visit's controls in the bar's View menu, as the menu bar holds them where there is one:
/// the way to point, and, in a menu of their own, Show Keys or Hide Keys and Customize Keys; and, on a device with no
/// menu bar, Show Keyboard or Hide Keyboard among them, and the Mac's own items where nothing else on the page has
/// them. They close the menu the controls fold into.
public struct WindowItemsState: Equatable, Sendable {
  /// "Keys", the menu that holds what is done with the keys row and the keyboard.
  public var keysMenu: String
  /// "Show Keys", or "Hide Keys" while the person's choice shows the keys row.
  public var keys: String
  /// "Customize Keys…".
  public var customize: String
  /// "Show Keyboard", or "Hide Keyboard" while Echo's keyboard is up or comes back by itself; nil while the keys
  /// row's own key does it, a hardware keyboard is attached, or the menu bar holds it.
  public var keyboard: String?
  /// Whether Echo's keyboard is up, or comes back by itself, which Hide Keyboard puts away.
  public var keyboardUp: Bool
  /// How fingers point on this Mac from now on, while controlling; nil otherwise.
  public var pointing: PointingItemState?
  /// The Mac's own items, in a menu named for it; nil while the menu bar or the keys row's All Keys holds them, and
  /// while none applies.
  public var mac: MacItemsState?
  /// "Actions", which opens the command palette: an item first in the menu the controls fold into and in the rail's
  /// menu; nil for none.
  public var palette: String?
  /// Whether Actions stands in the menu too: not while the page holds it under the thumb, as the keys row does.
  public var paletteInMenu = true
  /// The button that opens the card of the Mac's windows, which stands in the display's place; nil where the Mac can't
  /// be controlled, and where ``menuWindows`` has it.
  public var windows: WindowsButtonState?
  /// The same as an item of the menu, where the person's keys row has a key for the card; nil elsewhere.
  public var menuWindows: WindowsButtonState?
  /// "Full Screen", which has the picture fill the glass, or "Exit Full Screen" while it does; nil while no picture
  /// shows.
  public var fullScreen: String?
  /// Whether the picture fills the glass now.
  public var isFullScreen = false
  /// "Back", the way back to the list, where the window's own items stand beside a picture in place of the system's
  /// bar, which holds it otherwise; nil for none.
  public var back: String?

  /// Creates the state.
  public init(
    keysMenu: String,
    keys: String,
    customize: String,
    keyboard: String? = nil,
    keyboardUp: Bool = false,
    pointing: PointingItemState? = nil,
    mac: MacItemsState? = nil,
    palette: String? = nil,
    windows: WindowsButtonState? = nil,
    menuWindows: WindowsButtonState? = nil,
    back: String? = nil
  ) {
    self.keysMenu = keysMenu
    self.keys = keys
    self.customize = customize
    self.keyboard = keyboard
    self.keyboardUp = keyboardUp
    self.pointing = pointing
    self.mac = mac
    self.palette = palette
    self.windows = windows
    self.menuWindows = menuWindows
    self.back = back
  }
}
