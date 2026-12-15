import AppKit
import EchoTestSupport
import EchoUI
import EchoWire
import Observation
import Testing

@testable import EchoApp
@testable import EchoFront

@MainActor
struct MainMenuTests {
  // The visit's Mac, by name, as the app follows it.
  @Observable
  final class Visited {
    var name: String?
  }

  @Test("Fit and Actual Size are enabled only while choosing them changes the picture")
  func scaleItemsOnlyWhenTheyAct() throws {
    var viewer = ViewerMenuState(connected: true, canControl: true, controlling: false, showsStats: false, scale: .fit)
    let menu = MainMenu.make(actions(viewer: { viewer }))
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

  @Test("View's sound item says and does what the speaker over the picture does, greyed out while none shows")
  func soundItemMirrorsTheSpeaker() throws {
    var viewer = ViewerMenuState(connected: true, canControl: true, controlling: false, showsStats: false, scale: .fit)
    var pressed = 0
    let menu = MainMenu.make(actions(viewer: { viewer }, sound: { pressed += 1 }))
    let view = try #require(menu.items.first { $0.title == MenuBarWords.view }?.submenu)
    let item = try #require(view.items.first { $0.title == MenuBarWords.hearSound })
    let validation = try #require(item.target as? NSMenuItemValidation)
    #expect(item.keyEquivalent.isEmpty)
    #expect(!validation.validateMenuItem(item))
    viewer.soundHears = false
    viewer.soundTitle = "Mute Studio"
    #expect(validation.validateMenuItem(item))
    #expect(item.title == "Mute Studio")
    view.performActionForItem(at: try #require(view.items.firstIndex(of: item)))
    #expect(pressed == 1)
  }

  @Test("every key of Echo's menus is one MenuKeys holds, so the control shortcut is refused each one")
  func keysAreMenuKeys() {
    let menu = MainMenu.make(actions())
    let items = menu.items.flatMap { $0.submenu?.items ?? [] }
    let keyed = items.filter { !$0.keyEquivalent.isEmpty && $0.title != MenuBarWords.takeControl }
    let chords = keyed.compactMap { item in
      item.keyEquivalent.first.map { MenuChord($0, Modifiers(item.keyEquivalentModifierMask)) }
    }
    #expect(chords.count == keyed.count)
    #expect(Set(chords) == MenuKeys.chords)
  }

  @Test("the menu named for the Mac shows only during a visit, greyed out under the reason until its keys reach it")
  func macMenuFollowsTheVisit() async throws {
    let watching = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: nil, recording: false)
    let visit = Visited()
    var items: MacItemsState?
    var ran: [MacCommand] = []
    let menu = MainMenu.make(actions(macName: { visit.name }, macItems: { items }, run: { ran.append($0) }))
    let item = try #require(menu.items.first { $0.submenu?.delegate is MacMenu })
    #expect(item.isHidden)
    items = watching
    visit.name = "Studio"
    await eventually { item.title == "Studio" }
    #expect(!item.isHidden)
    let mac = try #require(item.submenu)
    mac.delegate?.menuNeedsUpdate?(mac)
    let reason = try #require(mac.items.first)
    #expect(reason.title == MacMenuWords.watching)
    #expect(!reason.isHidden)
    let quit = try #require(mac.items.first { $0.title == MacMenuWords.command(.quitApp) })
    let validation = try #require(quit.target as? NSMenuItemValidation)
    #expect(!validation.validateMenuItem(quit))
    items?.sends = true
    items?.reason = nil
    mac.delegate?.menuNeedsUpdate?(mac)
    #expect(reason.isHidden)
    #expect(validation.validateMenuItem(quit))
    mac.performActionForItem(at: try #require(mac.items.firstIndex(of: quit)))
    #expect(ran == [.quitApp])
  }

  @Test("the way out keeps one item through a visit and the next, greyed out without one, its last title kept")
  func leaveItemThroughVisits() throws {
    let visit = Visited()
    var items: MacItemsState?
    var title: String?
    let menu = MainMenu.make(actions(macName: { visit.name }, macItems: { items }, leaveTitle: { title }))
    let mac = try #require(menu.items.first { $0.submenu?.delegate is MacMenu }?.submenu)
    let leave = try #require(mac.items.last)
    let validation = try #require(leave.target as? NSMenuItemValidation)
    let shown = MacItemsPresenter.state(name: "Studio", symbol: "", viewer: nil, recording: false)
    // Connecting, waiting for approval, connected, reconnecting, the visit gone, then the next one connecting.
    let steps: [(MacItemsState?, String?)] = [
      (shown, nil), (shown, ViewerWords.cancel), (shown, ViewerWords.disconnect), (shown, ViewerWords.disconnect),
      (nil, nil), (shown, nil),
    ]
    var seen: [(Bool, String)] = []
    for (now, named) in steps {
      (items, title) = (now, named)
      seen.append((validation.validateMenuItem(leave), leave.title))
    }
    #expect(seen.map(\.0) == [true, true, true, true, false, true])
    #expect(
      seen.map(\.1) == [
        ViewerWords.disconnect, ViewerWords.cancel, ViewerWords.disconnect, ViewerWords.disconnect,
        ViewerWords.disconnect, ViewerWords.disconnect,
      ]
    )
  }

  @Test("the menu named for the Mac goes with the main menu, keeping nothing that keeps it")
  func macMenuGoesWithTheMainMenu() throws {
    weak var mac: MacMenu?
    weak var item: NSMenuItem?
    var found = false
    let visit = Visited()
    autoreleasepool {
      let menu = MainMenu.make(actions(macName: { visit.name }))
      item = menu.items.first { $0.submenu?.delegate is MacMenu }
      mac = item?.submenu?.delegate as? MacMenu
      found = item != nil && mac != nil
    }
    #expect(found)
    #expect(item == nil)
    #expect(mac == nil)
  }

  private func actions(
    viewer: @escaping () -> ViewerMenuState? = { nil },
    macName: @escaping @MainActor () -> String? = { nil },
    macItems: @escaping () -> MacItemsState? = { nil },
    run: @escaping (MacCommand) -> Void = { _ in },
    sound: @escaping () -> Void = {},
    leaveTitle: @escaping () -> String? = { nil }
  ) -> MainMenuActions {
    MainMenuActions(
      settings: {},
      checkUpdates: {},
      viewer: viewer,
      controlShortcut: { .standard },
      control: {},
      stats: {},
      sound: sound,
      scale: { _ in },
      sidebarShown: { nil },
      toggleSidebar: {},
      showWindow: {},
      macName: macName,
      macItems: macItems,
      run: run,
      spotlight: {},
      leaveTitle: leaveTitle,
      leave: {}
    )
  }
}
