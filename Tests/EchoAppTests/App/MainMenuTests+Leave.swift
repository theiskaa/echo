import AppKit
import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoFront
@testable import EchoViewer

extension MainMenuTests {
  // Where a visit's command is given: the window's header, or the main menu's own item.
  enum Giver {
    case header
    case menu
  }

  // Where the window stands as the command is given.
  enum Place {
    case windowed
    case fullScreen
    case enteringFullScreen
  }

  // What a way out did: whether the visit was left, and how often the window entered or left full screen.
  struct Left: Equatable {
    var left: Bool
    var toggles: Int
  }

  // How often the window entered or left full screen.
  final class Toggles {
    var count = 0
  }

  @Test("Disconnect in the header leaves landed full screen too, and the menu's Disconnect leaves only the visit")
  func disconnectFromEachPlace() async throws {
    for place in [Place.windowed, .fullScreen, .enteringFullScreen] {
      let header = try await leaving(at: place, by: .header)
      let menu = try await leaving(at: place, by: .menu)
      #expect(header == Left(left: true, toggles: place == .fullScreen ? 1 : 0))
      #expect(menu == Left(left: true, toggles: 0))
    }
  }

  @Test("while Echo closes, Disconnect in the header still leaves full screen, not the visit; the menu's does neither")
  func disconnectWhileClosing() async throws {
    #expect(try await leaving(at: .fullScreen, closing: true, by: .header) == Left(left: false, toggles: 1))
    #expect(try await leaving(at: .fullScreen, closing: true, by: .menu) == Left(left: false, toggles: 0))
  }

  @Test("a visit that ended by itself in full screen stays there, and Disconnect, from either place, only closes it")
  func disconnectOnceEnded() async throws {
    #expect(try await leaving(at: .fullScreen, ends: true, by: .header) == Left(left: true, toggles: 0))
    #expect(try await leaving(at: .fullScreen, ends: true, by: .menu) == Left(left: true, toggles: 0))
  }

  @Test("while Echo closes, View's Stats and Actual Size still reach the visit, and the header's same commands don't")
  func viewItemsWhileClosing() async throws {
    let (main, _, close) = try await onStage(at: .windowed, toggles: Toggles())
    defer { close() }
    let visit = try #require(main.echo.viewer?.visit)
    visit.isClosing = true
    main.send(.viewer(.toggleStats))
    main.send(.viewer(.scale(.actual)))
    #expect(visit.menu.showsStats == false)
    #expect(visit.menu.scale == .fit)
    let menu = MainMenu.make(bound(main))
    let view = try #require(menu.items.first { $0.title == MenuBarWords.view }?.submenu)
    view.performActionForItem(at: try #require(view.items.firstIndex { $0.title == MenuBarWords.stats }))
    view.performActionForItem(at: try #require(view.items.firstIndex { $0.title == MenuBarWords.actualSize }))
    #expect(visit.menu.showsStats == true)
    #expect(visit.menu.scale == .actual)
    visit.isClosing = false
    visit.disconnect()
  }

  // A visit to Studio with its picture on the card, the window at `place`; Echo closing as `closing` says, or the
  // visit ended there as `ends` says; then Disconnect given by `giver`, and what it did.
  private func leaving(
    at place: Place,
    closing: Bool = false,
    ends: Bool = false,
    by giver: Giver
  ) async throws -> Left {
    let toggles = Toggles()
    let (main, host, close) = try await onStage(at: place, toggles: toggles)
    defer { close() }
    let visit = try #require(main.echo.viewer?.visit)
    if ends {
      try await host.control.send(.notice(.ended))
      await eventually { visit.shown?.ended == true }
    }
    visit.isClosing = closing
    let before = toggles.count
    switch giver {
    case .header:
      main.send(.viewer(.leave))
    case .menu:
      let menu = MainMenu.make(bound(main))
      let mac = try #require(menu.items.first { $0.submenu?.delegate is MacMenu }?.submenu)
      mac.performActionForItem(at: mac.items.count - 1)
    }
    let left = Left(left: visit.shown == nil, toggles: toggles.count - before)
    visit.isClosing = false
    visit.disconnect()
    return left
  }

  // The main window's controller over a visit to Studio, let in and its picture on the card, the window at `place`,
  // full screen counted in `toggles`; with Studio's end of the link, and what ends the link.
  private func onStage(at place: Place, toggles: Toggles) async throws -> (MainController, Link, () -> Void) {
    let homeKey = KeyHash.sample("Home")
    let studioKey = KeyHash.sample("Studio")
    let (link, host, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false))
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "Home", identity: identity, store: store)),
      dial: { _, _, _, _, _ async throws(LinkError) in link },
      toggleFullScreen: { toggles.count += 1 }
    )
    let visit = try #require(main.echo.viewer?.visit)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await host.showPicture()
    await eventually { visit.shown?.letIn == true }
    await eventually { visit.session != nil }
    await visit.session?.pictureDrawn(PictureTag(generation: 1, frame: 0, qp: 0, isKey: true, isSharpening: false))
    await eventually { main.onStage }
    switch place {
    case .windowed:
      break
    case .fullScreen:
      _ = main.session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
      main.session.fullScreen.land(isFullScreen: true, band: .zero)
    case .enteringFullScreen:
      _ = main.session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
    }
    return (main, host, close)
  }

  // The main menu's own items, bound to the main window's controller as the app binds them.
  private func bound(_ main: MainController) -> MainMenuActions {
    let echo = main.echo
    let pane = main.pane
    return MainMenuActions(
      settings: {},
      checkUpdates: {},
      viewer: { echo.viewer?.visit.menu },
      controlShortcut: { main.preferences.controlShortcut },
      control: { echo.viewer?.visit.toggleControl() },
      stats: { echo.viewer?.visit.toggleStats() },
      sound: { echo.viewer?.visit.toggleSound() },
      scale: { echo.viewer?.visit.show(scale: $0) },
      zoom: { pane.step(in: $0) },
      sidebarShown: { main.sidebarShown },
      toggleSidebar: { main.toggleSidebar() },
      showWindow: {},
      macName: { echo.viewer?.visit.macMenuName },
      macAvailability: { echo.viewer?.visit.macAvailability(reaches: pane.isControlling, holding: pane.holdsKeys) },
      run: { pane.run($0) },
      spotlight: { pane.spotlight() },
      leaveTitle: { echo.viewer?.visit.leaveTitle },
      leave: { echo.viewer?.visit.send(.leave) }
    )
  }
}
