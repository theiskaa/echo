import EchoFront
import EchoUI
import SwiftUI

/// Echo's items in the menu bar on iOS, with the Mac's keys: Settings in the app's menu; Take Control, Show Keys or
/// Hide Keys, Customize Keys, Show Keyboard or Hide Keyboard while nothing on the stage brings the keyboard, the stats,
/// Fit and Actual Size in View, beside the system's sidebar and full-screen items; and, while a visit is open, a menu
/// named for the Mac with its displays, Switch Apps, Spotlight and Quit App there, and the way out. What Echo has no
/// use for, new items, saving, importing, printing, Find and the text styles, is taken away, so none of their keys is
/// the system's while the person controls the Mac. While the keys go to the Mac, Echo's own items drop their keys, so
/// those keys go there too, and stay a click away; while a shortcut is recorded they are off. Help has Gestures, the
/// gestures on the Mac's picture, which has no key. Each item applies only while the window in front
/// says so.
struct MobileCommands: Commands {
  @FocusedValue(\.mobileMenu) private var menu

  var body: some Commands {
    CommandGroup(replacing: .appSettings) {
      Button(MenuBarWords.settings) { menu?.send(.openSettings) }
        .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.settings) : nil)
        .disabled(menu?.state.settingsOn != true)
    }
    CommandGroup(replacing: .newItem) {}
    CommandGroup(replacing: .saveItem) {}
    CommandGroup(replacing: .importExport) {}
    CommandGroup(replacing: .printItem) {}
    CommandGroup(replacing: .textEditing) {}
    CommandGroup(replacing: .textFormatting) {}
    CommandGroup(replacing: .help) {
      Button(MobileMenuWords.gestures) { menu?.send(.showGestures) }
        .disabled(menu == nil)
    }
    CommandGroup(after: .sidebar) {
      Button(viewer?.controlTitle ?? MenuBarWords.takeControl) {
        menu?.send(.toggleControl)
      }
      .keyboardShortcut(KeyboardShortcut(menu?.state.shortcut ?? .standard))
      .disabled(menu?.state.toggles != true)
      Button(menu?.state.keysTitle ?? MobileMenuWords.showKeys) {
        menu?.send(.toggleKeys)
      }
      .disabled(menu?.state.keysOn != true)
      Button(KeyRowEditorWords.menuItem) {
        menu?.send(.customizeKeys)
      }
      .disabled(menu?.state.settingsOn != true)
      if let keyboard = menu?.state.keyboardTitle {
        Button(keyboard) {
          menu?.send(.toggleKeyboard)
        }
        .disabled(menu?.state.settingsOn != true)
      }
      if let pointing = menu?.state.pointingTitle {
        Button(pointing, systemImage: menu?.state.pointingSymbol ?? KeyRowSymbols.trackpadMode) {
          menu?.send(.switchPointing)
        }
      }
      Divider()
      Button(viewer?.statsTitle ?? MenuBarWords.stats) {
        menu?.send(.main(.viewer(.toggleStats)))
      }
      .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.stats) : nil)
      .disabled(menu?.state.statsOn != true)
      Divider()
      scaleItem(MenuBarWords.fit, .fit, key: MenuKeys.fit)
      scaleItem(MenuBarWords.actualSize, .actual, key: MenuKeys.actualSize)
      zoomItem(MobileWords.zoomIn, in: true, key: MobileMenuKeys.zoomInEqual)
      zoomItem(MobileWords.zoomOut, in: false, key: MobileMenuKeys.zoomOut)
      Divider()
    }
    if let mac = menu?.state.mac {
      CommandMenu(mac.items.name) {
        if !mac.displays.isEmpty {
          Picker(
            mac.items.name,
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
        sendItem(mac.items.switchApps, key: mac.remapped ? KeyboardShortcut(MobileMenuKeys.switchApps) : nil, mac: mac)
        {
          menu?.send(.switchApps)
        }
        sendItem(mac.items.spotlight, key: mac.remapped ? KeyboardShortcut(MobileMenuKeys.spotlight) : nil, mac: mac) {
          menu?.send(.spotlight)
        }
        sendItem(mac.items.quitApp, key: nil, mac: mac) {
          menu?.send(.quitApp)
        }
        Divider()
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
      isOn: Binding(
        get: { viewer?.scale == scale && menu?.state.between != true },
        set: { _ in menu?.send(.main(.viewer(.scale(scale)))) }
      )
    )
    .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(key) : nil)
    .disabled(menu?.state.scaleOn != true)
  }

  // Zoom In or Zoom Out, with its key while Echo's keys show, as Fit and Actual Size.
  private func zoomItem(_ title: String, in zoomingIn: Bool, key: MenuChord) -> some View {
    Button(title) { menu?.send(.zoom(in: zoomingIn)) }
      .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(key) : nil)
      .disabled(menu?.state.scaleOn != true)
  }

  // An item that sends the Mac a key iPadOS keeps, with its own key while that is remapped; on only while controlling.
  private func sendItem(_ title: String, key: KeyboardShortcut?, mac: MobileMacMenu, send: @escaping () -> Void)
    -> some View
  {
    Button(title, action: send)
      .keyboardShortcut(key)
      .disabled(!mac.items.sends)
  }
}
