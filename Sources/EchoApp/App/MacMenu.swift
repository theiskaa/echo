import AppKit
import EchoFront
import EchoUI

/// The menu named for the visited Mac in the main menu, while a visit is under way, as iOS's menu bar has it: Switch
/// Apps, Spotlight and the Mac's commands, each sent with its own keys alone, so each is a click away while macOS keeps
/// its key, as with system shortcuts off; greyed out under the reason while they can't reach the Mac; and the way out.
/// None has a key: while controlling, every key goes to the other Mac anyway. The item that opens it keeps it as its
/// represented object, since a menu holds its delegate weakly, and it keeps nothing that keeps it: it goes with the
/// main menu.
final class MacMenu: NSObject, NSMenuDelegate {
  private let actions: MainMenuActions
  private let reason = NSMenuItem.sectionHeader(title: "")

  private init(_ actions: MainMenuActions) {
    self.actions = actions
  }

  /// The main menu's item that opens the menu, named for the Mac, hidden without a visit.
  ///
  /// - Parameter actions: What its items read and do.
  /// - Returns: The item.
  static func item(_ actions: MainMenuActions) -> NSMenuItem {
    let mac = MacMenu(actions)
    let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    item.submenu = mac.menu()
    item.representedObject = mac
    follow(actions.macName) { [weak item] name in
      item?.title = name ?? ""
      item?.submenu?.title = name ?? ""
      item?.isHidden = name == nil
    }
    return item
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    let why = actions.macAvailability()?.reason
    reason.title = why ?? ""
    reason.isHidden = why == nil
  }

  // The menu: the reason, the Mac's items, and the way out.
  private func menu() -> NSMenu {
    let actions = actions
    let menu = NSMenu()
    menu.delegate = self
    menu.addItem(reason)
    let sends = { MenuAction.Look(enabled: actions.macAvailability()?.sends == true) }
    menu.addItem(MenuAction.item(MacMenuWords.switchApps, chord: nil, look: sends) { actions.run(.switchApp) })
    menu.addItem(MenuAction.item(MacMenuWords.spotlight, chord: nil, look: sends, action: actions.spotlight))
    for command in MacItemsPresenter.commands {
      menu.addItem(MenuAction.item(MacMenuWords.command(command), chord: nil, look: sends) { actions.run(command) })
    }
    menu.addItem(.separator())
    menu.addItem(
      MenuAction.item(
        ViewerWords.disconnect,
        chord: nil,
        look: { MenuAction.Look(enabled: actions.macAvailability() != nil, title: actions.leaveTitle()) },
        action: { actions.send(.leave) }
      )
    )
    return menu
  }
}
