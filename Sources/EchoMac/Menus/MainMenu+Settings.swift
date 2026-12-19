import AppKit
import EchoFront

extension MainMenu {
  /// Settings' items in View: the previous and next section in the sidebar's order, then each section in that order
  /// with its key, the one shown ticked.
  static func fillSettings(_ view: NSMenu, _ actions: MainMenuActions) {
    view.addItem(
      MenuAction.item(
        SettingsWords.previousSection,
        chord: MenuKeys.settingsPrevious,
        look: { MenuAction.Look(enabled: actions.settingsMenu()?.hasPrevious == true) }
      ) { actions.settingsSend(.previous) }
    )
    view.addItem(
      MenuAction.item(
        SettingsWords.nextSection,
        chord: MenuKeys.settingsNext,
        look: { MenuAction.Look(enabled: actions.settingsMenu()?.hasNext == true) }
      ) { actions.settingsSend(.next) }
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
