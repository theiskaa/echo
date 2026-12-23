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
    let identity = Identity.sample("home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    var visit = VisitShown.office()
    visit.chrome = PreviewStates.paused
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
        settings: .bare(.bare(main.preferences)),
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
    #expect(palette.chord == PaletteShortcut.menuControlling)
    // Nothing is over a window on its way into full screen, though nothing goes to the other Mac.
    _ = main.session.fullScreen.enter(from: .zero, within: nil, screen: 1, barStays: false)
    #expect(palette.chord == PaletteShortcut.menuControlling)
    main.toggleSidebar()
    #expect(palette.chord == PaletteShortcut.menu)
  }
}
