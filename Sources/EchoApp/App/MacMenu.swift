import AppKit
import EchoFront
import EchoUI

/// The menu named for the visited Mac in the main menu, while a visit is under way, as iOS's menu bar has it: Switch
/// Apps, Spotlight and the Mac's commands, each sent with its own keys alone, so each is a click away while macOS keeps
/// its key, as with system shortcuts off; greyed out under the reason while they can't reach the Mac; and the way out.
/// None has a key: while controlling, every key goes to the other Mac anyway. The menu keeps this as its delegate and
/// its item's represented object, since a delegate is held weakly.
final class MacMenu: NSObject, NSMenuDelegate {
  /// The main menu's item that opens it, named for the Mac, hidden without a visit.
  let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
  private let actions: MainMenuActions
  private let reason = NSMenuItem.sectionHeader(title: "")

  /// Builds the menu.
  ///
  /// - Parameter actions: What its items read and do.
  init(_ actions: MainMenuActions) {
    self.actions = actions
    super.init()
    let menu = NSMenu()
    menu.delegate = self
    menu.addItem(reason)
    let sends = { MenuAction.Look(enabled: actions.macItems()?.sends == true) }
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
        look: { MenuAction.Look(enabled: actions.macItems() != nil, title: actions.leaveTitle()) },
        action: actions.leave
      )
    )
    item.submenu = menu
    item.representedObject = self
    follow(actions.macName) { [item] name in
      item.title = name ?? ""
      item.submenu?.title = name ?? ""
      item.isHidden = name == nil
    }
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    let why = actions.macItems()?.reason
    reason.title = why ?? ""
    reason.isHidden = why == nil
  }
}
