import EchoFront
import EchoUI

/// What the window adds after a visit's controls in the bar's View menu. Show Keys or Hide Keys and Customize Keys are
/// always there, for the menu the controls fold into. On a device with no menu bar the bar also holds what the menu bar
/// would: Show Keyboard or Hide Keyboard and the Mac's own items. Actions, which opens the command palette, stands
/// first in the menu the controls fold into, where the page doesn't hold it already. Pure.
nonisolated enum WindowItems {
  /// The items.
  ///
  /// - Parameters:
  ///   - keys: Show Keys or Hide Keys.
  ///   - keyboard: Show Keyboard or Hide Keyboard, while either applies
  ///     (``keyboard(controls:covered:rowShows:hardwareKeyboard:up:)``).
  ///   - keyboardUp: Whether Echo's keyboard is up, or comes back by itself (``StageInput/keyboardAsked``).
  ///   - pointing: Use Trackpad or Use Touch, while controlling.
  ///   - mac: The Mac's own menu, as the menu bar would show it, while a visit is under way.
  ///   - windows: The button of the Mac's windows, while the Mac may be controlled.
  ///   - rowHoldsWindows: Whether the person's keys row has that button's key, so it stands in the menu instead.
  ///   - menuBar: Whether the device has a menu bar, which then holds the keyboard's item and the Mac's.
  /// - Returns: What the bar's View menu holds after the controls.
  static func state(
    keys: String,
    keyboard: String?,
    keyboardUp: Bool,
    pointing: PointingItemState?,
    mac: MobileMacMenu?,
    windows: WindowsButtonState?,
    rowHoldsWindows: Bool = false,
    menuBar: Bool
  ) -> WindowItemsState {
    guard !menuBar else {
      return WindowItemsState(
        keysMenu: MobileMenuWords.keys,
        keys: keys,
        customize: KeyRowEditorWords.menuItem,
        pointing: pointing,
        palette: PaletteWords.title,
        windows: rowHoldsWindows ? nil : windows,
        menuWindows: rowHoldsWindows ? windows : nil,
        back: MobileWords.back
      )
    }
    return WindowItemsState(
      keysMenu: MobileMenuWords.keys,
      keys: keys,
      customize: KeyRowEditorWords.menuItem,
      keyboard: keyboard,
      keyboardUp: keyboardUp,
      pointing: pointing,
      mac: mac?.items,
      palette: PaletteWords.title,
      windows: rowHoldsWindows ? nil : windows,
      menuWindows: rowHoldsWindows ? windows : nil,
      back: MobileWords.back
    )
  }

  /// The items without what the page already holds under the thumb: Actions while the keys row has it to
  /// press, and the Mac's own items while the row does, whose All Keys lists every one, or while none of them applies.
  /// A row dimmed as the picture is paused takes no press, so it holds nothing. Where Actions stands beside Take
  /// Control only the page's layout knows, which leaves it out of the menu then.
  ///
  /// - Parameters:
  ///   - items: The items.
  ///   - keys: The keys row, while it shows.
  /// - Returns: The items left.
  static func beside(_ items: WindowItemsState, keys: KeyRowState?) -> WindowItemsState {
    var items = items
    let pressable = keys?.isEnabled == true
    items.paletteInMenu = !(pressable && keys?.shows(.palette) == true)
    if pressable || items.mac?.sends == false {
      items.mac = nil
    }
    return items
  }

  /// Show Keyboard, or Hide Keyboard while Echo's keyboard is up or comes back by itself: a menu brings it up or puts
  /// it away only where nothing else on the stage does, while the person controls the Mac on a picture nothing
  /// covers, with no keys row, whose Keyboard key would, and no hardware keyboard.
  ///
  /// - Parameters:
  ///   - controls: Whether the person controls the Mac, or will once a paused picture comes back.
  ///   - covered: Whether the list of Macs, Settings or Help › Gestures is over the picture.
  ///   - rowShows: Whether the person's Show Keys shows the keys row now.
  ///   - hardwareKeyboard: Whether a hardware keyboard is attached.
  ///   - up: Whether Echo's keyboard is up, or comes back by itself (``StageInput/keyboardAsked``).
  /// - Returns: The item's title; nil while it doesn't apply.
  static func keyboard(controls: Bool, covered: Bool, rowShows: Bool, hardwareKeyboard: Bool, up: Bool) -> String? {
    guard controls, !covered, !rowShows, !hardwareKeyboard else {
      return nil
    }
    return up ? KeyRowKeyWords.hideKeyboard : KeyRowKeyWords.showKeyboard
  }
}
