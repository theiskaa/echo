import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import Foundation
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoMac

@MainActor
struct MainControllerTests {
  private func controller(
    _ preferences: Preferences,
    thisMac: Result<ThisMac, LinkError> = .failure(.identityUnavailable)
  ) -> MainController {
    .bare(preferences, thisMac: thisMac)
  }

  @Test("the sidebar the person hid stays hidden in the next window, and showing it over the card changes nothing")
  func toggleRemembered() throws {
    let defaults = PreferenceStore.inMemory()
    let first = controller(Preferences(defaults))
    first.toggleSidebar()
    #expect(controller(Preferences(defaults)).session.sidebar.hidden)
    let narrow = controller(Preferences(defaults))
    narrow.resized(to: CGSize(width: 600, height: 600))
    narrow.toggleSidebar()
    #expect(narrow.session.sidebar.overlay)
    #expect(Preferences(defaults).sidebarHidden)
  }

  @Test("the arrows leave the sidebar shown over the card for the next press, and a click on a row puts it away")
  func arrowsKeepSidebar() {
    let main = controller(Preferences(PreferenceStore.inMemory()))
    main.resized(to: CGSize(width: 600, height: 600))
    main.toggleSidebar()
    main.send(.step(to: .add))
    #expect(main.state.sidebar.selected == .add)
    #expect(main.overlayShown)
    main.send(.main(.select(.add)))
    #expect(!main.overlayShown)
  }

  @Test("a name typed shows at once; Esc puts it back, Save keeps it, and nothing after either counts")
  func editingThisMac() throws {
    let defaults = PreferenceStore.inMemory()
    let preferences = Preferences(defaults)
    let main = controller(preferences)
    main.send(.edit(.thisMac, .onRow))
    main.send(.editor(.name("Desk")))
    #expect(main.state.sidebar.thisMac.name == "Desk")
    main.send(.editor(.cancel))
    main.send(.editor(.save))
    #expect(preferences.looks.thisDevice == MacLook())
    #expect(main.state.sidebar.editor == nil)
    main.send(.edit(.thisMac, .inPlace))
    main.send(.editor(.name("Desk")))
    main.send(.editor(.save))
    main.send(.editor(.cancel))
    #expect(preferences.looks.thisDevice == MacLook(name: "Desk"))
  }

  @Test("anything else done in the window keeps the name being changed, and none is changed in place under a question")
  func editingEnds() throws {
    let defaults = PreferenceStore.inMemory()
    let preferences = Preferences(defaults)
    let main = controller(preferences)
    main.send(.edit(.thisMac, .onRow))
    main.send(.editor(.name("Desk")))
    main.send(.stay)
    #expect(preferences.looks.thisDevice == MacLook(name: "Desk"))
    main.session.switching = SwitchAsk(picked: .mac(choiceID: "Studio"), visit: 1)
    main.send(.edit(.thisMac, .inPlace))
    #expect(main.session.editing == nil)
  }

  @Test("Pair… from the panel keeps the name being changed, as anything else done in the window does")
  func panelFromSidebar() throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    var asked = 0
    let main = MainController.bare(preferences, addMac: { asked += 1 })
    main.send(.main(.edit(.thisMac, .onRow)))
    main.send(.main(.editor(.name("Desk"))))
    main.send(.panel(.addMac))
    #expect(asked == 1)
    #expect(preferences.looks.thisDevice == MacLook(name: "Desk"))
    #expect(main.session.editing == nil)
  }

  @Test("Allow… and Reopen under this Mac do what they do in Settings")
  func fixesFromSidebar() {
    var asked: [SettingsEvent] = []
    let main = MainController.bare(Preferences(PreferenceStore.inMemory()), settings: { asked.append($0) })
    let permission = Permission.accessibility.rawValue
    main.send(.panel(.allow(permission)))
    main.send(.panel(.reopen))
    #expect(asked == [.allow(permission), .reopen])
  }

  @Test("Show Code on a Mac that isn't shared turns sharing on before the code comes up, as a code needs it")
  func showCode() {
    let preferences = Preferences(PreferenceStore.inMemory())
    #expect(!preferences.shareThisMac)
    var shared: [Bool] = []
    let main = MainController.bare(preferences, openPairCode: { shared.append(preferences.shareThisMac) })
    main.send(.showCode)
    #expect(shared == [true])
  }

  @Test("Open System Settings on the pair page only opens Local Network's list")
  func opensLocalNetwork() {
    var asked: [SettingsEvent] = []
    let main = MainController.bare(Preferences(PreferenceStore.inMemory()), settings: { asked.append($0) })
    main.send(.openLocalNetwork)
    #expect(asked == [.openLocalNetwork])
  }

  @Test("with Local Network off the pair page and the panel say where to turn it on, until the person is back from it")
  func localNetworkOff() async {
    let isOff = Mutex(true)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      nearby: Nearby { NearbyLook(macs: [], browse: isOff.withLock(\.self) ? .refused : .underWay(after: .zero)) }
    )
    // The pair page shows once the Macs are read.
    await main.echo.refreshMacs()
    let lines = { () -> [String]? in
      guard case .pair(let page) = main.state.stage, page.look?.isLooking == false else {
        return nil
      }
      #expect((page.openSettings != nil) == isOff.withLock(\.self))
      #expect(page.look?.isMain != isOff.withLock(\.self))
      return [page.line, main.echo.panel(permissions: [:], macOS: .tahoe).emptyDetail]
    }
    main.send(.lookAgain)
    await main.echo.search.lookEnds()
    #expect(lines() == [MainWords.localNetworkOff, MainWords.localNetworkOff])
    isOff.withLock { $0 = false }
    main.keyChanged(isKey: true)
    await main.echo.search.lookEnds()
    #expect(lines() == [MainWords.addMacLine, MenuWords.noMacsDetail])
  }

  @Test("Rename… on a paired Mac starts from its own name and the name and icon chosen for it")
  func renameStarts() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    preferences.looks.keep(MacLook(name: "Desk", icon: .iMac), for: work.choiceID)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(work)
    let main = controller(preferences, thisMac: .success(ThisMac(name: "home", identity: identity, store: store)))
    await main.echo.refreshMacs()
    let listed = try #require(main.echo.directory.listed.first)
    main.send(.edit(.mac(listed.id), .onRow))
    let look = MacLook(name: "Desk", icon: .iMac)
    #expect(main.session.editing == MacEdit(.other(id: work.choiceID), place: .onRow, own: "work", look: look))
  }

  @Test("Forget… said yes to on a Mac's page forgets it, as Settings does, and its page and row offer it no more")
  func forgetFromPage() async throws {
    let preferences = Preferences(PreferenceStore.inMemory())
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(work)
    let main = controller(preferences, thisMac: .success(ThisMac(name: "home", identity: identity, store: store)))
    await main.echo.refreshMacs()
    let listed = try #require(main.echo.directory.listed.first)
    main.send(.select(.mac(listed.id)))
    let forget = try #require(main.state.sidebar.forgets[listed.id])
    main.send(.forget(forget.event))
    await eventually { main.echo.macs.isEmpty }
    #expect(main.state.sidebar.forgets.isEmpty)
  }

  @Test("Forget in Settings of the Mac open here leaves it first, as the window's Forget does")
  func forgetFromSettingsLeaves() async throws {
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)
    let main = try await opening(work) { _, name, _, _, _ async throws(LinkError) in
      do {
        try await ManualClock.never(.seconds(1))
      } catch {
        throw .unreachable(name)
      }
      throw .unreachable(name)
    }
    #expect(main.echo.viewer?.visit.visiting == "work.local")
    main.echo.send(.forgetOpened(id: work.rowID))
    #expect(main.echo.viewer?.visit.visiting == nil)
  }

  @Test("Forget of a Mac whose visit ended takes how it ended off the card, as its button would bring the Mac back")
  func forgetAfterEnding() async throws {
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let main = try await opening(work) { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) }
    await eventually { main.visit?.ended == true }
    main.echo.send(.forgetOpened(id: work.rowID))
    #expect(main.visit == nil)
  }

  @Test(
    "a Mac reads as out of reach on its row and page once its visit is lost, or left as the picture says Reconnecting",
    arguments: [true, false]
  )
  func outOfReach(lost: Bool) async throws {
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let (viewer, host, close) = Link.memoryPair(viewer: .sample("home"), host: work.key)
    defer { close() }
    let main = try await opening(work) { _, _, _, _, _ in viewer }
    try await host.welcome()
    await untilObserved { main.echo.directory.isHeard(at: "work.local") }
    let visit = try #require(main.echo.viewer?.visit)
    if lost {
      visit.end(.cantReach(afterDrop: true))
      #expect(main.state.sidebar.macs.map(\.detail) == [MacWords.cantReach])
    } else {
      let watching = try #require(visit.state.watched)
      visit.state.retry(from: watching)
      visit.state.reconnectingLasted()
    }
    visit.disconnect()
    #expect(main.state.sidebar.macs.map(\.detail) == [MacWords.cantReach])
    guard case .mac(let page) = main.state.stage else {
      Issue.record("work's own page didn't show")
      return
    }
    #expect(page.line == MacWords.cantReach)
  }

  @Test("a Mac being opened is cancelled by Esc until it lets this one in, never after, nor once the visit ended")
  func connecting() {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let connecting = { (visit: VisitShown?) in
      let main = MainController.bare(
        Preferences(PreferenceStore.inMemory()),
        thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
        visit: visit
      )
      return main.connecting
    }
    #expect(!connecting(nil))
    #expect(connecting(.office(letIn: false)))
    #expect(!connecting(.office(letIn: true, onStage: false)))
    #expect(!connecting(.office(letIn: false, ended: true)))
  }

  @Test("Esc is for the introduction's page to answer while a Mac pairs on it, and the window's once it is skipped")
  func connectingOnAPage() {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let preferences = Preferences(PreferenceStore.inMemory())
    preferences.shared.introduction.resolve(paired: false)
    let main = MainController.bare(
      preferences,
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      visit: .office(letIn: false)
    )
    #expect(!main.connecting)
    preferences.shared.introduction.skip()
    #expect(main.connecting)
  }

  @Test("Stats, shown from the window or hidden from the menu, leaves Settings' Show stats saying the same")
  func statsAreTheSetting() async throws {
    let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)
    let main = try await opening(work) { _, name, _, _, _ async throws(LinkError) in throw .unreachable(name) }
    main.send(.viewer(.toggleStats))
    #expect(main.visit?.chrome.showsStats == true)
    #expect(main.preferences.showStats)
    main.handle(.toggleStats, from: .menu)
    #expect(main.visit?.chrome.showsStats == false)
    #expect(!main.preferences.showStats)
  }

  // The window with `mac` paired and just opened, dialled as `dial` does.
  private func opening(_ mac: PairedMac, dial: @escaping ViewerSession.Dial) async throws -> MainController {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(mac)
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      dial: dial
    )
    await main.echo.refreshMacs()
    main.echo.open(try #require(mac.address))
    return main
  }
}
