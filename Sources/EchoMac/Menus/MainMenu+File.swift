import AppKit
import EchoFront

extension MainMenu {
  /// File's items: Pair…, which brings the main window forward on the pair page; Open, for the Mac chosen there; then
  /// Close, for the window in front.
  static func fillFile(_ file: NSMenu, _ actions: MainMenuActions, isRepeat: @escaping () -> Bool) {
    file.addItem(
      MenuAction.item(
        MainWords.pair,
        chord: MenuKeys.addMac,
        isRepeat: isRepeat,
        look: { MenuAction.Look(enabled: actions.addMacApplies()) },
        action: actions.addMac
      )
    )
    file.addItem(
      MenuAction.item(
        MacWords.open,
        chord: MenuKeys.open,
        isRepeat: isRepeat,
        look: { MenuAction.Look(enabled: actions.openApplies()) },
        action: actions.open
      )
    )
    file.addItem(.separator())
    file.addItem(
      NSMenuItem(
        title: MainMenuWords.close,
        action: #selector(NSWindow.performClose(_:)),
        chord: MenuKeys.close
      )
    )
  }
}
