import AppKit
import EchoFront

extension MainMenu {
  /// Settings' items in View: Back and Forward through the pages seen, then each section in the sidebar's order with
  /// its key, the one shown ticked.
  static func fillSettings(_ view: NSMenu, _ actions: MainMenuActions) {
    view.addItem(
      MenuAction.item(
        SettingsWords.back,
        chord: MenuKeys.settingsBack,
        look: { MenuAction.Look(enabled: actions.settingsMenu()?.canGoBack == true) }
      ) { actions.settingsSend(.back) }
    )
    view.addItem(
      MenuAction.item(
        SettingsWords.forward,
        chord: MenuKeys.settingsForward,
        look: { MenuAction.Look(enabled: actions.settingsMenu()?.canGoForward == true) }
      ) { actions.settingsSend(.forward) }
    )
    view.addItem(.separator())
    for (section, chord) in zip(SettingsPresenter.sections, MenuKeys.settingsSections) {
      view.addItem(
        MenuAction.item(
          section.title,
          chord: chord,
          look: {
            let shown = actions.settingsMenu()?.section
            return MenuAction.Look(enabled: shown != nil, on: shown == section)
          }
        ) { actions.settingsSend(.choose(section)) }
      )
    }
  }
}
