import EchoFront
import EchoUI
import SwiftUI

/// Echo's items in the menu bar on iOS, with the Mac's keys: Settings in the app's menu; the stats, Fit and Actual
/// Size in View, beside the system's sidebar and full-screen items; and, while a visit is open, a menu named for the
/// Mac with its displays and the way out. What Echo has no use for, new items, saving, importing and printing, is
/// taken away. Each item applies only while the window in front says so.
struct MobileCommands: Commands {
  @FocusedValue(\.mobileMenu) private var menu

  var body: some Commands {
    CommandGroup(replacing: .appSettings) {
      Button(MenuBarWords.settings) { menu?.send(.openSettings) }
        .keyboardShortcut(KeyboardShortcut(MenuKeys.settings))
        .disabled(menu == nil)
    }
    CommandGroup(replacing: .newItem) {}
    CommandGroup(replacing: .saveItem) {}
    CommandGroup(replacing: .importExport) {}
    CommandGroup(replacing: .printItem) {}
    CommandGroup(after: .sidebar) {
      Button(viewer?.showsStats == true ? MenuBarWords.hideStats : MenuBarWords.stats) {
        menu?.send(.main(.viewer(.toggleStats)))
      }
      .keyboardShortcut(KeyboardShortcut(MenuKeys.stats))
      .disabled(viewer?.connected != true)
      Divider()
      scaleItem(MenuBarWords.fit, .fit, key: MenuKeys.fit)
      scaleItem(MenuBarWords.actualSize, .actual, key: MenuKeys.actualSize)
      Divider()
    }
    if let mac = menu?.state.mac {
      CommandMenu(mac.name) {
        if !mac.displays.isEmpty {
          Picker(
            mac.name,
            selection: Binding(get: { mac.shownDisplay }, set: { menu?.send(.main(.viewer(.showDisplay($0)))) })
          ) {
            ForEach(Array(mac.displays.enumerated()), id: \.offset) { index, name in
              Text(name)
                .tag(index)
            }
          }
          .pickerStyle(.inline)
          .labelsHidden()
          Divider()
        }
        Button(mac.leave) { menu?.send(.main(.viewer(.leave))) }
      }
    }
  }

  private var viewer: ViewerMenuState? {
    menu?.state.viewer
  }

  // Fit or Actual Size, checked while the picture is at it.
  private func scaleItem(_ title: String, _ scale: ViewerScale, key: MenuChord) -> some View {
    Toggle(
      title,
      isOn: Binding(get: { viewer?.scale == scale }, set: { _ in menu?.send(.main(.viewer(.scale(scale)))) })
    )
    .keyboardShortcut(KeyboardShortcut(key))
    .disabled(viewer?.connected != true)
  }
}
