/// What the window adds after a visit's controls in the bar's View menu, as the menu bar holds them where there is
/// one: Show Keys or Hide Keys and Customize Keys, and, on a device with no menu bar, Show Keyboard or Hide Keyboard
/// and the Mac's own items. One column wide they close the menu the controls fold into.
public struct WindowItemsState: Equatable, Sendable {
  /// "Show Keys", or "Hide Keys" while the person's choice shows the keys row.
  public var keys: String
  /// "Customize Keys…".
  public var customize: String
  /// "Show Keyboard", or "Hide Keyboard" while Echo's keyboard is up; nil while the keys row's own key does it, a
  /// hardware keyboard is attached, or the menu bar holds it.
  public var keyboard: String?
  /// Whether Echo's keyboard is up, which Hide Keyboard puts away.
  public var keyboardUp: Bool
  /// Use Trackpad or Use Touch, how fingers point on this Mac from now on, while controlling; nil otherwise.
  public var pointing: PointingItemState?
  /// The Mac's own items, in a menu named for it; nil while the menu bar holds them.
  public var mac: MacItemsState?
  /// Whether they stand in a View menu of their own after the controls while the window is two columns wide, as on a
  /// device with no menu bar to hold them.
  public var ownMenu: Bool
  /// "Actions", the item that opens the command palette, first in the menu the controls fold into and in the rail's
  /// name's menu; nil for none.
  public var palette: String?
  /// "Back", the way back to the list, where the window's own items stand beside a picture in place of the system's
  /// bar, which holds it otherwise; nil for none.
  public var back: String?

  /// Creates the state.
  public init(
    keys: String,
    customize: String,
    keyboard: String? = nil,
    keyboardUp: Bool = false,
    pointing: PointingItemState? = nil,
    mac: MacItemsState? = nil,
    ownMenu: Bool = false,
    palette: String? = nil,
    back: String? = nil
  ) {
    self.keys = keys
    self.customize = customize
    self.keyboard = keyboard
    self.keyboardUp = keyboardUp
    self.pointing = pointing
    self.mac = mac
    self.ownMenu = ownMenu
    self.palette = palette
    self.back = back
  }
}
