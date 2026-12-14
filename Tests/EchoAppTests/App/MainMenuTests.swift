import AppKit
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoFront

@MainActor
struct MainMenuTests {
  @Test("Fit and Actual Size are enabled only while choosing them changes the picture")
  func scaleItemsOnlyWhenTheyAct() throws {
    var viewer = ViewerMenuState(connected: true, canControl: true, controlling: false, showsStats: false, scale: .fit)
    let menu = MainMenu.make(
      MainMenuActions(
        settings: {},
        checkUpdates: {},
        viewer: { viewer },
        controlShortcut: { .standard },
        control: {},
        stats: {},
        scale: { _ in },
        sidebarShown: { nil },
        toggleSidebar: {},
        showWindow: {}
      )
    )
    let items = menu.items.flatMap { $0.submenu?.items ?? [] }
    let scaling = items.filter { [MenuBarWords.fit, MenuBarWords.actualSize].contains($0.title) }
    try #require(scaling.count == 2)
    let enabled = {
      scaling.map { item in
        let validation = item.target as? NSMenuItemValidation
        return validation?.validateMenuItem(item) == true
      }
    }
    #expect(enabled() == [false, false])
    viewer.scales = true
    #expect(enabled() == [true, true])
  }

  @Test("every key of Echo's menus is one MenuKeys holds, so the control shortcut is refused each one")
  func keysAreMenuKeys() {
    let menu = MainMenu.make(
      MainMenuActions(
        settings: {},
        checkUpdates: {},
        viewer: { nil },
        controlShortcut: { .standard },
        control: {},
        stats: {},
        scale: { _ in },
        sidebarShown: { nil },
        toggleSidebar: {},
        showWindow: {}
      )
    )
    let items = menu.items.flatMap { $0.submenu?.items ?? [] }
    let keyed = items.filter { !$0.keyEquivalent.isEmpty && $0.title != MenuBarWords.takeControl }
    let chords = keyed.compactMap { item in
      item.keyEquivalent.first.map { MenuChord($0, Modifiers(item.keyEquivalentModifierMask)) }
    }
    #expect(chords.count == keyed.count)
    #expect(Set(chords) == MenuKeys.chords)
  }
}
