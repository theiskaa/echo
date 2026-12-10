import EchoFront
import EchoUI
import SwiftUI

/// Echo's items in the menu bar on iOS, with the Mac's keys: Settings in the app's menu; Take Control, the stats, Fit
/// and Actual Size in View, beside the system's sidebar and full-screen items; and, while a visit is open, a menu named
/// for the Mac with its displays, Switch Apps and Spotlight there, and the way out. What Echo has no use for, new
/// items, saving, importing, printing, Find and the text styles, is taken away, so none of their keys is the
/// system's while the person controls the Mac. While the keys go to the Mac, Echo's own items with keys are off, so
/// their keys go there too, and the system's Quit is taken away, so ⌘Q quits the Mac's app and not Echo; Take Control,
/// which gives control back, and the Mac's items, stay on. Each item applies only while the window in front says so.
struct MobileCommands: Commands {
  @FocusedValue(\.mobileMenu) private var menu

  var body: some Commands {
    CommandGroup(replacing: .appSettings) {
      Button(MenuBarWords.settings) { menu?.send(.openSettings) }
        .keyboardShortcut(KeyboardShortcut(MenuKeys.settings))
        .disabled(menu == nil || quiet)
    }
    // The system's own Quit takes ⌘Q before any view sees it; while the keys go to the Mac it is gone, and back after.
    if quiet {
      CommandGroup(replacing: .appTermination) {}
    }
    CommandGroup(replacing: .newItem) {}
    CommandGroup(replacing: .saveItem) {}
    CommandGroup(replacing: .importExport) {}
    CommandGroup(replacing: .printItem) {}
    CommandGroup(replacing: .textEditing) {}
    CommandGroup(replacing: .textFormatting) {}
    CommandGroup(after: .sidebar) {
      Button(viewer?.controlling == true ? MenuBarWords.giveBack : MenuBarWords.takeControl) {
        menu?.send(.toggleControl)
      }
      .keyboardShortcut(KeyboardShortcut(menu?.state.shortcut ?? .mobileStandard))
      .disabled(menu?.state.toggles != true)
      Divider()
      Button(viewer?.showsStats == true ? MenuBarWords.hideStats : MenuBarWords.stats) {
        menu?.send(.main(.viewer(.toggleStats)))
      }
      .keyboardShortcut(KeyboardShortcut(MenuKeys.stats))
      .disabled(viewer?.connected != true || quiet)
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
        sendItem(mac.switchApps, key: mac.remapped ? KeyboardShortcut(MobileMenuKeys.switchApps) : nil, mac: mac) {
          menu?.send(.switchApps)
        }
        sendItem(mac.spotlight, key: mac.remapped ? KeyboardShortcut(MobileMenuKeys.spotlight) : nil, mac: mac) {
          menu?.send(.spotlight)
        }
        Divider()
        Button(mac.leave) { menu?.send(.main(.viewer(.leave))) }
      }
    }
  }

  private var viewer: ViewerMenuState? {
    menu?.state.viewer
  }

  private var quiet: Bool {
    menu?.state.quiet == true
  }

  // Fit or Actual Size, checked while the picture is at it.
  private func scaleItem(_ title: String, _ scale: ViewerScale, key: MenuChord) -> some View {
    Toggle(
      title,
      isOn: Binding(get: { viewer?.scale == scale }, set: { _ in menu?.send(.main(.viewer(.scale(scale)))) })
    )
    .keyboardShortcut(KeyboardShortcut(key))
    .disabled(viewer?.connected != true || quiet)
  }

  // An item that sends the Mac a key iPadOS keeps, with its own key while that is remapped; on only while controlling.
  private func sendItem(_ title: String, key: KeyboardShortcut?, mac: MobileMacMenu, send: @escaping () -> Void)
    -> some View
  {
    Button(title, action: send)
      .keyboardShortcut(key)
      .disabled(!mac.sends)
  }
}
