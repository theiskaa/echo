import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Observation
import Synchronization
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

  // What the menu named for the Mac shows as it opens: whether the way out applies and its title, whether Quit App
  // applies, and the reason over the items, nil while hidden.
  struct Shown: Equatable {
    var leaves: Bool
    var title: String
    var quits: Bool
    var reason: String?
  }

  // The links a visit's dials reach, in turn; a dial past them finds nobody.
  final class Dials: Sendable {
    private let links: Mutex<[Link]>

    init(_ links: [Link]) {
      self.links = Mutex(links)
    }

    func next(_ name: String) throws(LinkError) -> Link {
      guard let link = links.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
        throw .unreachable(name)
      }
      return link
    }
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
    let watching = MacItemsPresenter.availability(viewer: nil, recording: false)
    let visit = Visited()
    var items: MacItemsAvailability?
    var ran: [MacCommand] = []
    let menu = MainMenu.make(actions(macName: { visit.name }, macAvailability: { items }, run: { ran.append($0) }))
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
    items?.reason = nil
    mac.delegate?.menuNeedsUpdate?(mac)
    #expect(reason.isHidden)
    #expect(validation.validateMenuItem(quit))
    mac.performActionForItem(at: try #require(mac.items.firstIndex(of: quit)))
    #expect(ran == [.quitApp])
  }

  @Test("the menu named for the Mac follows a real visit and the next, its way out keeping the last title it had")
  func macMenuThroughVisits() async throws {
    let homeKey = KeyHash.sample("Home")
    let studioKey = KeyHash.sample("Studio")
    let (unpaired, office, closeOffice) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (paired, studio, closeStudio) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer {
      closeOffice()
      closeStudio()
    }
    let controller = try await viewer(dialling: [unpaired, paired], paired: studioKey)
    let visit = controller.visit
    var reaches = true
    var holding = false
    let menu = MainMenu.make(
      actions(
        macName: { visit.macMenuName },
        macAvailability: { visit.macAvailability(reaches: reaches, holding: holding) },
        leaveTitle: { visit.leaveTitle }
      )
    )
    let mac = try #require(menu.items.first { $0.submenu?.delegate is MacMenu }?.submenu)
    let reason = try #require(mac.items.first)
    let quit = try #require(mac.items.first { $0.title == MacMenuWords.command(.quitApp) })
    let leave = try #require(mac.items.last)
    // The way out's state and title, the quit item's state, and the reason over the items, as a click shows them.
    let shown = { () -> Shown in
      mac.delegate?.menuNeedsUpdate?(mac)
      let said = reason.isHidden ? nil : reason.title
      return Shown(leaves: applies(leave), title: leave.title, quits: applies(quit), reason: said)
    }
    // Connecting: nothing to name the way out yet, so it keeps the title it starts with.
    visit.connect(to: "100.64.0.7", called: "100.64.0.7", expecting: nil, typed: true)
    #expect(visit.leaveTitle == nil)
    #expect(shown() == Shown(leaves: true, title: ViewerWords.disconnect, quits: false, reason: MacMenuWords.paused))
    // Waiting for the person on the other Mac: Cancel.
    try await office.pairByHand()
    await eventually { visit.leaveTitle == ViewerWords.cancel }
    #expect(shown() == Shown(leaves: true, title: ViewerWords.cancel, quits: false, reason: MacMenuWords.paused))
    // The visit ends there: greyed out, still saying Cancel.
    closeOffice()
    await eventually { visit.shown?.ended == true }
    #expect(visit.leaveTitle == nil)
    #expect(shown() == Shown(leaves: false, title: ViewerWords.cancel, quits: false, reason: nil))
    // The next visit gets in: Disconnect, and the items say why they don't reach the Mac yet.
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await studio.letIn()
    await eventually { visit.shown?.letIn == true }
    #expect(shown() == Shown(leaves: true, title: ViewerWords.disconnect, quits: false, reason: MacMenuWords.paused))
    // Covered, and input sent elsewhere with a key held: the reason follows at once.
    visit.cover(true)
    #expect(shown().reason == MacMenuWords.covered)
    visit.cover(false)
    (reaches, holding) = (false, true)
    #expect(shown().reason == MacMenuWords.paused)
    // Reconnecting: still Disconnect.
    closeStudio()
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    #expect(shown() == Shown(leaves: true, title: ViewerWords.disconnect, quits: false, reason: MacMenuWords.paused))
    // Left: greyed out, the title kept.
    visit.send(.leave)
    #expect(visit.leaveTitle == nil)
    #expect(shown() == Shown(leaves: false, title: ViewerWords.disconnect, quits: false, reason: nil))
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

  // Whether an item applies, as its target says when the menu opens.
  private func applies(_ item: NSMenuItem) -> Bool {
    guard let validation = item.target as? NSMenuItemValidation else {
      return false
    }
    return validation.validateMenuItem(item)
  }

  // The main window's controller on a bare pane, this Mac paired with `paired`, its dials reaching `links` in turn.
  private func viewer(dialling links: [Link], paired: KeyHash) async throws -> ViewerController {
    let preferences = Preferences(PreferenceStore.inMemory())
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: paired, mayConnectHere: false))
    let dials = Dials(links)
    return ViewerController(
      thisMac: ThisMac(name: "Home", identity: identity, store: store),
      preferences: preferences,
      pane: .bare(preferences),
      dial: { _, name, _, _, _ async throws(LinkError) in try dials.next(name) },
      signals: .coolMac,
      asks: ViewerAsks(present: {}, download: {}, changed: {})
    )
  }

  private func actions(
    viewer: @escaping () -> ViewerMenuState? = { nil },
    macName: @escaping @MainActor () -> String? = { nil },
    macAvailability: @escaping () -> MacItemsAvailability? = { nil },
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
      macAvailability: macAvailability,
      run: run,
      spotlight: {},
      leaveTitle: leaveTitle,
      leave: {}
    )
  }
}
