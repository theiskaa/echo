import AppKit
import EchoFront

/// The menu Echo's Dock icon shows: Give Back Control while controlling, a way out that needs neither the keys nor the
/// window's own menus, as when the picture fills the screen; nothing otherwise.
enum DockMenu {
  /// The menu for the visit as it is now.
  ///
  /// - Parameters:
  ///   - viewer: What the View menu shows of the visit; nil without one.
  ///   - giveBack: Gives control back, and never takes it.
  /// - Returns: The menu, or nil while not controlling.
  static func make(_ viewer: ViewerMenuState?, giveBack: @escaping () -> Void) -> NSMenu? {
    guard viewer?.controlling == true else {
      return nil
    }
    let menu = NSMenu()
    menu.addItem(MenuAction.item(MenuBarWords.giveBack, chord: nil, action: giveBack))
    return menu
  }
}
