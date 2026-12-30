import EchoFront
import EchoUI
import SwiftUI

/// Echo's items in the menu bar on iOS, with the Mac's keys: Settings in the app's menu; Add a Device and Open in File;
/// Actions, which opens the command palette with ⌘K, or ⌃⌘K while keys go to the Mac, then Take Control, Show Keys or
/// Hide Keys, Customize Keys, Show Keyboard or Hide Keyboard while nothing on the stage brings the keyboard, the stats,
/// Full Screen, Fit, Actual Size and Look Again in View, beside the system's sidebar and full-screen items; and, while
/// a visit is open, a menu named for the Mac with its displays, Always Open on This Display, Switch Apps, Spotlight and
/// the Mac's commands there, greyed out under the reason while they can't reach it, and the way out. What Echo has no
/// use for, new windows, saving, importing, printing, Find and the text styles, is taken away, so none of their keys is
/// the system's while the person controls the Mac. While the keys go to the Mac, Echo's own items drop their keys, so
/// those keys go there too, and stay a click away; while a shortcut is recorded they are off. Help has Gestures, the
/// gestures on the Mac's picture, which has no key. While the introduction is over the window it rests, as do Actions,
/// Add a Device, Open, Show Keys and Look Again. Each item applies only while the window in front says so.
struct MobileCommands: Commands {
  @FocusedValue(\.mobileMenu) private var menu

  var body: some Commands {
    CommandGroup(replacing: .appSettings) {
      Button(MenuBarWords.settings) { menu?.send(.openSettings) }
        .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.settings) : nil)
        .disabled(menu?.state.settingsOn != true)
    }
    CommandGroup(replacing: .newItem) {
      Button(MacWords.addMac) { menu?.send(.main(.select(.add))) }
        .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.addMac) : nil)
        .disabled(menu?.state.addsMac != true)
      Button(MacWords.open) {
        if let open = menu?.state.open {
          menu?.send(.main(open))
        }
      }
      .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.open) : nil)
      // Held down, its key would open a Mac again as soon as the message that it can't be reached came up.
      .buttonRepeatBehavior(.disabled)
      .disabled(menu?.state.open == nil)
    }
    CommandGroup(replacing: .saveItem) {}
    CommandGroup(replacing: .importExport) {}
    CommandGroup(replacing: .printItem) {}
    CommandGroup(replacing: .textEditing) {}
    CommandGroup(replacing: .textFormatting) {}
    CommandGroup(replacing: .help) {
      Button(MobileMenuWords.gestures) { menu?.send(.showGestures) }
        .disabled(menu?.state.introducing != false)
    }
    CommandGroup(after: .sidebar) {
      Button(PaletteWords.title, systemImage: PaletteSymbols.palette) {
        menu?.send(.openPalette)
      }
      .keyboardShortcut(KeyboardShortcut(PaletteShortcut.chord(showsKeys: menu?.state.showsKeys ?? true)))
      .disabled(menu?.state.opensPalette != true)
      Divider()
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
      .disabled(menu?.state.customizesKeys != true)
      if let keyboard = menu?.state.keyboardTitle {
        Button(keyboard) {
          menu?.send(.toggleKeyboard)
        }
        .disabled(menu?.state.settingsOn != true)
      }
      if let pointing = menu?.state.pointing {
        Button(pointing.title, systemImage: pointing.symbol) {
          menu?.send(.switchPointing)
        }
      }
      if let sound = viewer?.soundTitle, let hears = viewer?.soundHears {
        Button(sound) {
          menu?.send(.main(.viewer(.wantSound(hears))))
        }
        .disabled(menu?.state.settingsOn != true)
      }
      Divider()
      Button(viewer?.statsTitle ?? MenuBarWords.stats) {
        menu?.send(.main(.viewer(.toggleStats)))
      }
      .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.stats) : nil)
      .disabled(menu?.state.statsOn != true)
      Divider()
      if let fullScreen = menu?.state.fullScreen {
        Button(fullScreen) {
          menu?.send(.main(.toggleFullScreen))
        }
        .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.fullScreen) : nil)
        .disabled(menu?.state.scaleOn != true)
      }
      scaleItem(MenuBarWords.fit, .fit, key: MenuKeys.fit)
      scaleItem(MenuBarWords.actualSize, .actual, key: MenuKeys.actualSize)
      zoomItem(MobileWords.zoomIn, in: true, key: MenuKeys.zoomIn)
      zoomItem(MobileWords.zoomOut, in: false, key: MenuKeys.zoomOut)
      Divider()
      Button(MacWords.lookAgain) { menu?.send(.main(.lookAgain)) }
        .keyboardShortcut(menu?.state.showsKeys == true ? KeyboardShortcut(MenuKeys.lookAgain) : nil)
        .buttonRepeatBehavior(.disabled)
        .disabled(menu?.state.looksAgain != true)
      Divider()
    }
    if let mac = menu?.state.mac {
      CommandMenu(mac.items.name) {
        if !mac.displays.isEmpty {
          Picker(
            mac.items.name,
            selection: Binding(
              get: { mac.shownDisplay },
              set: { id in
                if let id {
                  menu?.send(.main(.viewer(.showDisplay(id))))
                }
              }
            )
          ) {
            ForEach(mac.displays) { display in
              Text(display.name)
                .tag(display.id)
            }
          }
          .pickerStyle(.inline)
          .labelsHidden()
          Divider()
          Toggle(
            mac.alwaysOpenItem,
            isOn: Binding(
              get: { mac.opensOnShown },
              set: { menu?.send(.main(.viewer(.alwaysOpen(on: $0 ? mac.shownDisplay : nil)))) }
            )
          )
          Divider()
        }
        MacCommandItems(
          mac.items,
          switchAppsKey: mac.remapped ? KeyboardShortcut(MobileMenuKeys.switchApps) : nil,
          spotlightKey: mac.remapped ? KeyboardShortcut(MobileMenuKeys.spotlight) : nil
        ) { menu?.send($0) }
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
        get: { viewer?.scale == scale && viewer?.zoom.between != true },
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
}
