import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestSupport
import EchoUI
import Testing

@testable import EchoFront
@testable import EchoMac

extension MainMenuTests {
  @Test("File stands between Echo and Edit, and Close is its last item and in no other menu")
  func fileStands() async throws {
    let menu = MainMenu.make(bound(try await home()))
    #expect(menu.items.prefix(3).map(\.title) == [MenuWords.title, MainMenuWords.file, MainMenuWords.edit])
    #expect(menu.items[1].submenu?.items.last?.title == MainMenuWords.close)
    let closes = menu.items.filter { item in
      item.submenu?.items.contains { $0.title == MainMenuWords.close } == true
    }
    #expect(closes == [menu.items[1]])
  }

  @Test("⌘N opens the window on the pair page, chosen before the window comes forward")
  func pairs() async throws {
    let main = try await home()
    var cameOnPage: [Bool] = []
    let menu = MainMenu.make(bound(main, showWindow: { cameOnPage.append(main.pairingShows) }))
    #expect(!main.pairingShows)
    #expect(menu.performKeyEquivalent(with: try NSEvent.command("n", shift: false, code: KeyCode.n)))
    #expect(cameOnPage == [true])
  }

  @Test("Pair… in File is greyed while its page is in front or a Mac let this one in, and lit with the window behind")
  func pairApplies() async throws {
    let main = try await home()
    var isKey = true
    let menu = MainMenu.make(bound(main, mainIsKey: { isKey }))
    let pair = try #require(menu.items[1].submenu?.items.first)
    #expect(pair.title == MainWords.pair)
    #expect(applies(pair))
    main.send(.select(.add))
    #expect(!applies(pair))
    isKey = false
    #expect(applies(pair))
    main.echo.viewer?.visit.shown = .office(letIn: false)
    #expect(applies(pair))
    main.echo.viewer?.visit.shown = .office()
    #expect(!applies(pair))
  }

  @Test("⌘O opens the Mac chosen while the window is in front, and Open in File is greyed behind another window")
  func opens() async throws {
    let main = try await home()
    var isKey = false
    let menu = MainMenu.make(bound(main, mainIsKey: { isKey }))
    let open = try #require(menu.items[1].submenu?.items.first { $0.title == MacWords.open })
    #expect(!applies(open))
    isKey = true
    #expect(applies(open))
    #expect(menu.performKeyEquivalent(with: try NSEvent.command("o", shift: false, code: KeyCode.o)))
    #expect(main.echo.viewer?.visit.visiting == "Studio.local")
    main.echo.viewer?.visit.disconnect()
  }

  // The main window's controller with Studio paired, whose page it shows.
  private func home() async throws -> MainController {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
    try await store.remember(studio)
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "Home", identity: identity, store: store))
    )
    await main.echo.refreshMacs()
    return main
  }
}
