import CoreGraphics
import EchoFront
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct MainWindowTests {
  private let preferences = Preferences(PreferenceStore.inMemory())

  @Test("Cancel in the title band answers the mouse while a message fills the card under it")
  func cancelOverMessage() throws {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let main = MainController.bare(
      preferences,
      thisMac: .success(ThisMac(name: "Home", identity: identity, store: store)),
      dial: { _, name, _, _, _ async throws(LinkError) in
        try? await ManualClock.never(.seconds(1))
        throw .unreachable(name)
      }
    )
    let visit = try #require(main.echo.viewer?.visit)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    defer { visit.disconnect() }
    let window = window(over: main)
    window.draw(PreviewStates.mainChecking)
    let width = try #require(window.contentView?.bounds.width)
    let cancel = CGPoint(x: width - MainLayout.headerRoom - ViewerLayout.control / 2, y: WindowChrome.centreLine)
    try window.click(at: cancel)
    #expect(visit.visiting == nil)
  }

  // The window over `main`, with no update to look for and Reduce Motion off.
  private func window(over main: MainController) -> MainWindow {
    let updates = UpdateController(
      configuration: .fixture(source: nil),
      preferences: preferences,
      gate: FakeSessions().gate,
      steps: UpdateSteps(
        check: { _ throws(UpdateFailure) in throw .invalid },
        prepare: { _, _, _ throws(UpdateFailure) in throw .invalid },
        install: { _, _, _, _ in },
        othersGone: {},
        recover: { true }
      ),
      quit: {},
      warning: { _ in nil },
      offered: {}
    )
    return MainWindow(
      controller: main,
      pane: main.pane,
      updates: updates,
      refreshes: ManualRefreshes().seam,
      reduceMotion: { false }
    )
  }
}
