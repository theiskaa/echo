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
    let first = menu.items.prefix(3)
    #expect(first.map(\.title) == [MenuWords.title, MainMenuWords.file, MainMenuWords.edit])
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

  @Test("⌘N and its row ask for the pair page, whose title VoiceOver then goes to, even where the arrows came to it")
  func pairAsked() async throws {
    let main = try await home()
    let menu = MainMenu.make(bound(main))
    // Nil while the page isn't in front.
    let isAsked = { () -> Bool? in
      if case .pair(let page) = main.state.stage { page.isAsked } else { nil }
    }
    main.send(.step(to: .add))
    #expect(isAsked() == false)
    main.send(.select(.add))
    #expect(isAsked() == true)
    main.send(.step(to: .mac("Studio.local")))
    main.send(.step(to: .add))
    #expect(isAsked() == false)
    #expect(menu.performKeyEquivalent(with: try NSEvent.command("n", shift: false, code: KeyCode.n)))
    #expect(isAsked() == true)
  }

  @Test("Pair… in File is greyed with its page in front, under a sheet too, or its question, and lit from behind")
  func pairApplies() async throws {
    let main = try await home()
    var isKey = true
    var sheetIsKey = false
    let menu = MainMenu.make(bound(main, mainIsKey: { isKey }, sheetIsKey: { sheetIsKey }))
    let pair = try #require(menu.items[1].submenu?.items.first)
    #expect(pair.title == MacWords.pair)
    #expect(applies(pair))
    main.send(.select(.add))
    #expect(!applies(pair))
    (isKey, sheetIsKey) = (false, true)
    #expect(!applies(pair))
    sheetIsKey = false
    #expect(applies(pair))
    isKey = true
    main.echo.viewer?.visit.shown = .office()
    #expect(applies(pair))
    main.send(.select(.add))
    #expect(!applies(pair))
  }

  @Test("⌘N over a Mac's picture asks first: Stay keeps it, and Leave ends it, full screen too, and shows the page")
  func pairAsks() async throws {
    let toggles = Toggles()
    let (main, _, close) = try await onStage(at: .fullScreen, toggles: toggles)
    defer { close() }
    let menu = MainMenu.make(bound(main))
    let key = try NSEvent.command("n", shift: false, code: KeyCode.n)
    #expect(menu.performKeyEquivalent(with: key))
    #expect(main.state.prompt?.title == MainWords.leaveToPair("Studio"))
    main.send(.stay)
    #expect(main.state.prompt == nil)
    #expect(main.onStage)
    #expect(menu.performKeyEquivalent(with: key))
    main.send(.confirmSwitch)
    #expect(main.visit == nil)
    #expect(main.pairingShows)
    #expect(toggles.count == 1)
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

  @Test("⌘R looks for the Macs once, with Actions open too, and is greyed while a look runs or a picture is in front")
  func looksAgain() async throws {
    // With no Mac paired, a look here asks nothing of the network.
    let main = try await home(paired: [])
    // Actions has the keys while it is open over the main window, which isn't key then.
    var isOpen = true
    var actions = bound(main, mainIsKey: { false })
    actions.paletteApplies = { isOpen }
    let menu = MainMenu.make(actions)
    let view = try #require(menu.items.first { $0.title == MenuBarWords.view }?.submenu)
    let look = try #require(view.items.first { $0.title == MacWords.lookAgain })
    #expect(applies(look))
    #expect(menu.performKeyEquivalent(with: try NSEvent.command("r", shift: false, code: KeyCode.r)))
    #expect(main.echo.isLooking)
    #expect(!applies(look))
    await main.echo.search.lookEnds()
    #expect(applies(look))
    isOpen = false
    #expect(!applies(look))
    isOpen = true
    main.echo.viewer?.visit.shown = .office()
    #expect(!applies(look))
  }

  @Test("while a page of the introduction shows the items of ⌘N, ⌘O and ⌘R are greyed, and lit again once it is over")
  func restUnderTheIntroduction() async throws {
    let main = try await home()
    let menu = MainMenu.make(bound(main))
    let titles = [MacWords.pair, MacWords.open, MacWords.lookAgain]
    let items = menu.items.flatMap { $0.submenu?.items ?? [] }
    let resting = items.filter { titles.contains($0.title) }
    let lit = { resting.filter { applies($0) } }
    try #require(resting.map(\.title) == titles && lit() == resting)
    main.preferences.shared.introduction = IntroductionProgress(
      kept: IntroductionStep.add.rawValue,
      steps: IntroductionProgress.mac,
      used: false
    )
    #expect(lit().isEmpty)
    main.send(.introduction(.next))
    #expect(lit() == resting)
  }

  @Test("⌘N, ⌘O and ⌘R held down run once, and ⌘- held goes on zooming out")
  func heldKeys() async throws {
    var ran = 0
    var actions = bound(try await home())
    (actions.addMac, actions.open, actions.lookAgain) = ({ ran += 1 }, { ran += 1 }, { ran += 1 })
    actions.addMacApplies = { true }
    actions.openApplies = { true }
    actions.lookAgainApplies = { true }
    actions.zoom = { _ in ran += 1 }
    var viewer = ViewerMenuState(connected: true, canControl: true, controlling: false, showsStats: false, scale: .fit)
    viewer.scales = true
    viewer.zoom = ZoomStanding(scale: .actual, between: true, zoomsIn: true, zoomsOut: true)
    actions.viewer = { viewer }
    let menu = MainMenu.make(actions)
    for (key, code) in [("n", KeyCode.n), ("o", KeyCode.o), ("r", KeyCode.r)] {
      ran = 0
      #expect(menu.performKeyEquivalent(with: try NSEvent.command(key, shift: false, code: code)))
      #expect(menu.performKeyEquivalent(with: try NSEvent.stroke(code, key, flags: .command, isARepeat: true)))
      #expect(ran == 1)
    }
    ran = 0
    #expect(menu.performKeyEquivalent(with: try NSEvent.stroke(27, "-", flags: .command, isARepeat: true)))
    #expect(ran == 1)
  }

  @Test("a greyed item still answers the repeats of a key that runs it once, as one no item answers beeps")
  func heldWhileGreyed() {
    // Asked outright: for a key made up in a test AppKit says the greyed item answered, and beeps.
    for isRepeat in [false, true] {
      let item = MenuAction.item(
        "",
        chord: nil,
        isRepeat: { isRepeat },
        look: { MenuAction.Look(enabled: false) },
        action: {}
      )
      #expect(applies(item) == isRepeat)
    }
  }

  private static let studio = PairedMac(
    name: "Studio",
    address: "Studio.local",
    key: .sample("Studio"),
    mayConnectHere: false
  )

  // The main window's controller with Studio paired, whose page it shows, or with `paired`.
  private func home(paired: [PairedMac] = [Self.studio]) async throws -> MainController {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    for mac in paired {
      try await store.remember(mac)
    }
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "Home", identity: identity, store: store))
    )
    await main.echo.refreshMacs()
    return main
  }
}
