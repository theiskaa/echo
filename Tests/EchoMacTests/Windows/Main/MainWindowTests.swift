import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoHost
import EchoLink
import EchoTestClock
import EchoTestSupport
import SwiftUI
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct MainWindowTests {
  private let preferences = Preferences(PreferenceStore.inMemory())

  @Test("a window closed as it opens a Mac, or while it looks for some, is left drawn at rest: nothing moves unseen")
  func closesAtRest() throws {
    let identity = Identity.sample("Home")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    let main = MainController.bare(
      preferences,
      thisMac: .success(ThisMac(name: "Home", identity: identity, store: store))
    )
    main.echo.lookForMacs()
    let window = window(over: main)
    window.draw(PreviewStates.mainConnecting)
    window.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: window))
    // Closed in full screen, it lands out of it only now.
    window.windowDidExitFullScreen(Notification(name: NSWindow.didExitFullScreenNotification, object: window))
    let drawn = try #require(window.contentView?.subviews.first as? NSHostingView<MainView<PictureStage>>)
    #expect(drawn.rootView.state.stage == main.state.stage)
    #expect(main.state.sidebar.isLooking)
    #expect(!drawn.rootView.state.sidebar.isLooking)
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
