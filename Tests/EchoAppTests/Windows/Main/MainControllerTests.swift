import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoApp

@MainActor
struct MainControllerTests {
  private func controller(
    _ preferences: Preferences,
    thisMac: Result<ThisMac, LinkError> = .failure(.identityUnavailable)
  ) -> MainController {
    let nowhere = FileManager.default.temporaryDirectory.appending(path: "echo-tests-main-nowhere")
    let hidden = HiddenWindows()
    let pane = PicturePane.bare(preferences, leftOut: hidden)
    let echo = EchoController(
      thisMac: thisMac,
      tailnet: Tailnet { [] },
      nearby: Nearby { [] },
      preferences: preferences,
      hidden: hidden,
      makeViewer: { thisMac, onChange in
        ViewerController(
          thisMac: thisMac,
          preferences: preferences,
          pane: pane,
          signals: .coolMac,
          asks: ViewerAsks(present: {}, download: {}, changed: onChange)
        )
      },
      folders: DropFolders(
        arrivals: nowhere,
        kept: nowhere
      )
    )
    return MainController(
      echo: echo,
      preferences: preferences,
      permissions: PermissionWatch(),
      pane: pane,
      router: PanelRouter(
        echo: echo,
        checkUpdates: {},
        open: { echo.open($0) },
        openSettings: { _ in },
        openSetup: {},
        openPairCode: {}
      ),
      toggleFullScreen: {}
    )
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
    main.session.switching = SwitchAsk(choiceID: "Studio", visit: 1)
    main.send(.edit(.thisMac, .inPlace))
    #expect(main.session.editing == nil)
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
    await eventually { main.echo.directory.listed.count == 1 }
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
    await eventually { main.echo.directory.listed.count == 1 }
    let listed = try #require(main.echo.directory.listed.first)
    main.send(.select(.mac(listed.id)))
    let forget = try #require(main.state.sidebar.forgets[listed.id])
    main.send(.forget(try #require(forget.mac.forgetEvent)))
    await eventually { main.echo.macs.isEmpty }
    #expect(main.state.sidebar.forgets.isEmpty)
  }
}
