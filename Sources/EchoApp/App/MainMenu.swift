import AppKit
import EchoFront
import EchoUI

/// The menus a regular app shows while the main window is open: About, Settings, Hide and Quit, Edit, the command
/// palette, a visit's control, stats, sound and scale, or Settings' sections while it is key, the sidebar and full
/// screen, the menu named
/// for the visited Mac (``MacMenu``), and Window with the main window in it. Each View item says whether it applies and
/// is on as its menu opens. While controlling, the picture takes every shortcut but the control shortcut before the
/// menus see it, ⌃⌘S too.
enum MainMenu {
  /// Builds the menus, and makes Window the menu AppKit lists the windows in.
  ///
  /// - Parameter actions: What the menus' own items read and do.
  /// - Returns: The main menu.
  static func make(_ actions: MainMenuActions) -> NSMenu {
    let hold = ZoomKeyHold(viewer: actions.viewer)
    let menu = MainMenuBar(hold: hold)
    menu.addItem(submenu(MenuWords.title) { fillApp($0, actions) })
    menu.addItem(submenu(MainMenuWords.edit, fill: fillEdit))
    menu.addItem(view(actions, hold: hold))
    menu.addItem(MacMenu.item(actions))
    let window = submenu(MainMenuWords.window) { fillWindow($0, actions) }
    menu.addItem(window)
    NSApplication.shared.windowsMenu = window.submenu
    return menu
  }

  private static func fillApp(_ app: NSMenu, _ actions: MainMenuActions) {
    app.addItem(
      NSMenuItem(
        title: MainMenuWords.about,
        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
        keyEquivalent: ""
      )
    )
    app.addItem(MenuAction.item(MenuWords.checkUpdates, chord: nil, action: actions.checkUpdates))
    app.addItem(.separator())
    app.addItem(MenuAction.item(MenuBarWords.settings, chord: MenuKeys.settings, action: actions.settings))
    app.addItem(.separator())
    app.addItem(
      NSMenuItem(title: MainMenuWords.hide, action: #selector(NSApplication.hide(_:)), chord: MenuKeys.hide)
    )
    app.addItem(
      NSMenuItem(
        title: MainMenuWords.hideOthers,
        action: #selector(NSApplication.hideOtherApplications(_:)),
        chord: MenuKeys.hideOthers
      )
    )
    app.addItem(
      NSMenuItem(
        title: MainMenuWords.showAll,
        action: #selector(NSApplication.unhideAllApplications(_:)),
        keyEquivalent: ""
      )
    )
    app.addItem(.separator())
    app.addItem(
      NSMenuItem(
        title: MenuWords.quit,
        action: #selector(NSApplication.terminate(_:)),
        chord: MenuKeys.quit
      )
    )
  }

  private static func fillEdit(_ edit: NSMenu) {
    edit.addItem(
      NSMenuItem(
        title: MainMenuWords.copy,
        action: #selector(NSText.copy(_:)),
        chord: MenuKeys.copy
      )
    )
    edit.addItem(
      NSMenuItem(
        title: MainMenuWords.paste,
        action: #selector(NSText.paste(_:)),
        chord: MenuKeys.paste
      )
    )
    edit.addItem(
      NSMenuItem(
        title: MainMenuWords.selectAll,
        action: #selector(NSText.selectAll(_:)),
        chord: MenuKeys.selectAll
      )
    )
  }

  // A visit's own items: control, stats, sound and the picture's scale, each saying whether it applies as the menu
  // opens: enabled only while choosing it acts. Sound has no key, as keys go to the other Mac while controlling.
  private static func fillVisit(_ view: NSMenu, _ actions: MainMenuActions, hold: ZoomKeyHold) {
    let controlItem = MenuAction.item(
      MenuBarWords.takeControl,
      chord: nil,
      look: {
        let now = actions.viewer()
        return MenuAction.Look(
          enabled: now?.canControl == true,
          title: now?.controlTitle ?? MenuBarWords.takeControl
        )
      },
      action: { actions.send(.toggleControl) }
    )
    // Its keys show the shortcut the person chose, changed as they choose another. The picture takes the shortcut
    // itself, by its key's place; the menu answers it only while no picture shows.
    follow(actions.controlShortcut) { shortcut in
      controlItem.keyEquivalent = shortcut.character
      controlItem.keyEquivalentModifierMask = shortcut.modifiers.eventFlags
    }
    view.addItem(controlItem)
    view.addItem(
      MenuAction.item(
        MenuBarWords.stats,
        chord: MenuKeys.stats,
        look: {
          let now = actions.viewer()
          return MenuAction.Look(enabled: now?.connected == true, title: now?.statsTitle ?? MenuBarWords.stats)
        },
        action: { actions.send(.toggleStats) }
      )
    )
    view.addItem(
      MenuAction.item(
        MenuBarWords.hearSound,
        chord: nil,
        look: {
          let now = actions.viewer()
          return MenuAction.Look(enabled: now?.soundHears != nil, title: now?.soundTitle ?? MenuBarWords.hearSound)
        },
        action: actions.sound
      )
    )
    view.addItem(.separator())
    hold.items = fillZoom(view, actions)
    view.addItem(
      MenuAction.item(
        MenuBarWords.fit,
        chord: MenuKeys.fit,
        look: {
          let now = actions.viewer()
          return MenuAction.Look(enabled: now?.scales == true, on: now?.scale == .fit)
        }
      ) { actions.send(.scale(.fit)) }
    )
    view.addItem(
      MenuAction.item(
        MenuBarWords.actualSize,
        chord: MenuKeys.actualSize,
        look: {
          let now = actions.viewer()
          return MenuAction.Look(enabled: now?.scales == true, on: now?.scale == .actual && now?.zoom.between == false)
        }
      ) { actions.send(.scale(.actual)) }
    )
  }

  // Zoom In and Zoom Out, a step each, above Fit: Zoom In answers ⌘= as well as ⌘+, through a hidden twin, as ⌘+ is
  // typed with Shift on most keyboards. Zoom Out is greyed at Fit, Zoom In at the most. Returns the three items.
  private static func fillZoom(_ view: NSMenu, _ actions: MainMenuActions) -> [NSMenuItem] {
    let zoomsIn = {
      let now = actions.viewer()
      return MenuAction.Look(enabled: now?.scales == true && now?.zoom.zoomsIn == true)
    }
    let zoomIn = MenuAction.item(MenuBarWords.zoomIn, chord: MenuKeys.zoomIn, look: zoomsIn) { actions.zoom(true) }
    let twin = MenuAction.item(MenuBarWords.zoomIn, chord: MenuKeys.zoomInEqual, look: zoomsIn) { actions.zoom(true) }
    twin.isHidden = true
    twin.allowsKeyEquivalentWhenHidden = true
    let zoomsOut = {
      let now = actions.viewer()
      return MenuAction.Look(enabled: now?.scales == true && now?.zoom.zoomsOut == true)
    }
    let zoomOut = MenuAction.item(MenuBarWords.zoomOut, chord: MenuKeys.zoomOut, look: zoomsOut) { actions.zoom(false) }
    let items = [zoomIn, twin, zoomOut]
    for item in items {
      view.addItem(item)
    }
    return items
  }

  // View: the command palette, a visit's items, or Settings' while it is key (``ViewMenuItems``), then the window's
  // own.
  private static func view(_ actions: MainMenuActions, hold: ZoomKeyHold) -> NSMenuItem {
    var visit: [NSMenuItem] = []
    var settings: [NSMenuItem] = []
    let item = submenu(MenuBarWords.view) { view in
      fillPalette(view, actions)
      view.addItem(.separator())
      let own = view.items.count
      fillVisit(view, actions, hold: hold)
      view.addItem(.separator())
      visit = Array(view.items.dropFirst(own))
      fillSettings(view, actions)
      view.addItem(.separator())
      settings = Array(view.items.dropFirst(own + visit.count))
      fillWindowView(view, actions)
    }
    ViewMenuItems.swap(item, visit: visit, settings: settings) { actions.settingsMenu() != nil }
    return item
  }

  // Command Palette…, which its key opens over the main window: ⌘K, or ⌃⌘K while the keys go to the other Mac, as ⌘K
  // is that Mac's then. A hidden twin answers ⌃⌘K always.
  private static func fillPalette(_ view: NSMenu, _ actions: MainMenuActions) {
    let applies = { MenuAction.Look(enabled: actions.paletteApplies()) }
    let item = MenuAction.item(
      MainMenuWords.palette,
      chord: PaletteShortcut.menu,
      look: applies,
      action: actions.palette
    )
    follow(actions.paletteChord) { chord in
      item.keyEquivalent = chord.character
      item.keyEquivalentModifierMask = chord.modifiers.eventFlags
    }
    let twin = MenuAction.item(
      MainMenuWords.palette,
      chord: PaletteShortcut.menuControlling,
      look: applies,
      action: actions.palette
    )
    twin.isHidden = true
    twin.allowsKeyEquivalentWhenHidden = true
    view.addItem(item)
    view.addItem(twin)
  }

  // Settings' items in View, as System Settings has them: back and forward through the sections visited, then each
  // section in the sidebar's order with its key, the one shown ticked.
  private static func fillSettings(_ view: NSMenu, _ actions: MainMenuActions) {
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

  // The window's own items in View: the sidebar and full screen.
  private static func fillWindowView(_ view: NSMenu, _ actions: MainMenuActions) {
    // For the main window or Settings while it is key: Hide while the sidebar shows, beside the card or over it.
    view.addItem(
      MenuAction.item(
        MainWords.hideSidebar,
        chord: MenuKeys.sidebar,
        look: {
          let shown = actions.sidebarShown()
          let title = shown == false ? MainWords.showSidebar : MainWords.hideSidebar
          return MenuAction.Look(enabled: shown != nil, title: title)
        },
        action: actions.toggleSidebar
      )
    )
    // AppKit's own item: it says Enter or Exit, and AppKit adds no second one beside it.
    view.addItem(
      NSMenuItem(
        title: MainMenuWords.enterFullScreen,
        action: #selector(NSWindow.toggleFullScreen(_:)),
        chord: MenuKeys.fullScreen
      )
    )
  }

  private static func fillWindow(_ window: NSMenu, _ actions: MainMenuActions) {
    window.addItem(
      NSMenuItem(
        title: MainMenuWords.minimize,
        action: #selector(NSWindow.performMiniaturize(_:)),
        chord: MenuKeys.minimize
      )
    )
    window.addItem(
      NSMenuItem(title: MainMenuWords.zoom, action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
    )
    window.addItem(
      NSMenuItem(
        title: MainMenuWords.close,
        action: #selector(NSWindow.performClose(_:)),
        chord: MenuKeys.close
      )
    )
    window.addItem(.separator())
    window.addItem(MenuAction.item(MainWords.windowTitle, chord: nil, action: actions.showWindow))
    window.addItem(
      NSMenuItem(
        title: MainMenuWords.bringAllToFront,
        action: #selector(NSApplication.arrangeInFront(_:)),
        keyEquivalent: ""
      )
    )
  }

  private static func submenu(_ title: String, fill: (NSMenu) -> Void) -> NSMenuItem {
    let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
    let menu = NSMenu(title: title)
    fill(menu)
    item.submenu = menu
    return item
  }
}
