import EchoFront
import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront
@testable import EchoMac
@testable import EchoUI

@MainActor
struct PaletteControllerTests {
  @Test("over a paused picture with Control chosen the palette's key is ⌃⌘K, and ⌘K once the sidebar is over it")
  func chordOverPause() {
    var visit = VisitShown.office()
    visit.chrome = PreviewStates.paused
    let (main, palette) = made(visit)
    #expect(palette.chord == PaletteShortcut.menuControlling)
    // Nothing is over a window on its way into full screen, though nothing goes to the other Mac.
    _ = main.session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
    #expect(palette.chord == PaletteShortcut.menuControlling)
    main.toggleSidebar()
    #expect(palette.chord == PaletteShortcut.menu)
  }

  @Test("Actions leaves Pair… out while its page is up as asked for, not as the arrows came to it, or its question is")
  func listsPair() async {
    let (home, atHome) = made(nil)
    let (visiting, overVisit) = made(.office())
    let lists = { (palette: PaletteController) in palette.rows.contains { $0.action == .addMac } }
    // The pair page shows once the Macs are read.
    await home.echo.refreshMacs()
    home.send(.step(to: .add))
    #expect(lists(atHome) && lists(overVisit))
    home.send(.select(.add))
    visiting.send(.select(.add))
    #expect(!lists(atHome) && !lists(overVisit))
  }

  // The main window's controller, with `visit` open or none, and the palette over it, as the app makes them.
  private func made(_ visit: VisitShown?) -> (MainController, PaletteController) {
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let main = MainController.bare(
      Preferences(PreferenceStore.inMemory()),
      thisMac: .success(ThisMac(name: "home", identity: identity, store: store)),
      visit: visit
    )
    let palette = PaletteController(
      echo: main.echo,
      preferences: main.preferences,
      actions: MainMenuActions(
        main: main,
        settings: Later { .bare(.bare(main.preferences)) },
        mainIsKey: { true },
        sheetIsKey: { false },
        checkUpdates: {},
        showWindow: {}
      ),
      showDisplay: { _ in },
      covered: { main.pane.input.echoIsOver() },
      host: { nil },
      holdInput: { _ in }
    )
    return (main, palette)
  }
}
