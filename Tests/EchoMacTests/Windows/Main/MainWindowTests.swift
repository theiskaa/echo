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

  @Test("the window is on its way from setting off into full screen or out of it until it lands, fails to, or closes")
  func onItsWay() {
    let main = MainController.bare(preferences)
    let window = window(over: main)
    let told = Notification(name: NSWindow.willEnterFullScreenNotification, object: window)
    let setsOff = [window.windowWillEnterFullScreen, window.windowWillExitFullScreen]
    let ends = [
      window.windowDidEnterFullScreen,
      window.windowDidExitFullScreen,
      { _ in window.windowDidFailToEnterFullScreen(window) },
      { _ in window.windowDidFailToExitFullScreen(window) },
      { _ in window.endAnyScreenChange() },
    ]
    for setOff in setsOff {
      for end in ends {
        setOff(told)
        #expect(main.pane.input.person.isOnItsWay)
        end(told)
        #expect(!main.pane.input.person.isOnItsWay)
      }
    }
  }

  @Test("macOS draws the window itself from minimising to its return, or to its close in the Dock")
  func drawnByMacOS() {
    let main = MainController.bare(preferences)
    let window = window(over: main)
    let told = Notification(name: NSWindow.willMiniaturizeNotification, object: window)
    for ends in [window.windowDidDeminiaturize, { _ in window.endAnyScreenChange() }] {
      window.windowWillMiniaturize(told)
      #expect(main.pane.isDrawnByMacOS)
      ends(told)
      #expect(!main.pane.isDrawnByMacOS)
    }
  }

  @Test("the window goes into full screen by itself only while a device sees this Mac, even one that may just watch")
  func ownWayIn() async {
    let main = MainController.bare(preferences)
    let window = window(over: main)
    #expect(window.customWindowsToEnterFullScreen(for: window) == nil)
    await main.echo.heard(.using(controls: false))
    #expect(window.customWindowsToEnterFullScreen(for: window) == [window])
  }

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
