import AppKit
import EchoFront
import EchoLink
import EchoUI
import SwiftUI

/// Setup: opens at launch until the person is done, then the main window opens.
final class SetupController: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private let hosting: FittingHostingView<SetupView>
  private let handler: SettingsHandler
  private let finished: () -> Void
  private let pairCode: () -> Void
  private var following: Following?

  /// Creates Setup, unseen.
  ///
  /// - Parameters:
  ///   - handler: What Setup's rows do.
  ///   - pairCode: Shows the code an iPhone or iPad scans to pair, over Settings.
  ///   - finished: Runs once the person closes Setup with Done.
  init(handler: SettingsHandler, pairCode: @escaping () -> Void, finished: @escaping () -> Void) {
    self.handler = handler
    self.pairCode = pairCode
    self.finished = finished
    hosting = FittingHostingView(
      rootView: SetupView(state: Self.state(handler), most: Self.room(on: NSScreen.main), send: { _ in }) { _ in }
    )
    hosting.sizingOptions = [.intrinsicContentSize]
    // Setup runs under the transparent title bar, its hero clear of it by its own inset. The title bar's safe area
    // would come only once the view is in the window, after the window is sized, and push the footer out of it.
    hosting.safeAreaRegions = []
    window = NSWindow(
      contentRect: .zero,
      styleMask: [.titled, .closable, .fullSizeContentView],
      backing: .buffered,
      defer: true
    )
    super.init()
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.title = SetupWords.title
    window.contentView = hosting.pinnedToTop()
    window.isReleasedWhenClosed = false
    window.delegate = self
    hosting.resized = { [weak self] in
      self?.fit($0)
    }
  }

  /// Shows Setup, or brings it to the front.
  func show() {
    guard following == nil else {
      NSApplication.shared.activate()
      window.makeKeyAndOrderFront(nil)
      return
    }
    handler.permissions.begin()
    handler.echo.lookForMacs()
    following = follow { [handler] in
      Self.state(handler)
    } apply: { [weak self] in
      self?.draw($0)
    }
    window.setContentSize(hosting.fittingSize)
    window.center()
    NSApplication.shared.activate()
    window.makeKeyAndOrderFront(nil)
  }

  private func draw(_ state: SetupState) {
    hosting.rootView = SetupView(
      state: state,
      most: Self.room(on: window.screen ?? NSScreen.main),
      send: { [weak self] in self?.handle($0) },
      choose: { [weak self] in self?.choose($0) }
    )
  }

  // The most Setup's content is drawn: the screen's room for the window, so on a short screen its rows scroll.
  private static func room(on screen: NSScreen?) -> CGFloat {
    screen?.visibleFrame.height ?? .infinity
  }

  // On another screen the room is that screen's.
  func windowDidChangeScreen(_ notification: Notification) {
    guard following != nil else {
      return
    }
    draw(Self.state(handler))
  }

  // A row coming or going, such as Screen Recording with Share this Mac, resizes the window as the system does,
  // keeping its top edge, in step with the rows.
  private func fit(_ size: NSSize) {
    guard window.isVisible else {
      return
    }
    window.fit(size, over: Motion.crossFade)
  }

  // Whether Tailscale is installed is read, not followed, and the person may have installed it or signed in to it
  // meanwhile: Setup looks again and reads it afresh each time it comes back to the front. Nothing polls.
  func windowDidBecomeKey(_ notification: Notification) {
    guard following != nil else {
      return
    }
    handler.echo.lookForMacs()
    draw(Self.state(handler))
  }

  func windowWillClose(_ notification: Notification) {
    handler.permissions.end()
    following?.stop()
    following = nil
  }

  // Show Code opens the sheet that pairs an iPhone or iPad, which Settings holds; the rest are Settings' rows.
  private func handle(_ event: SettingsEvent) {
    guard event != .showPairCode else {
      pairCode()
      return
    }
    handler.handle(event, from: .setup)
  }

  /// Ends Setup. Later ends it as Done does, so leaving a permission off on purpose doesn't bring it back at every
  /// launch; only Done opens the main window as Setup closes.
  ///
  /// - Parameter choice: Done, or Later while something is left.
  func choose(_ choice: SetupChoice) {
    window.close()
    handler.preferences.setupDone = true
    if choice == .done {
      finished()
    }
  }

  private static func state(_ handler: SettingsHandler) -> SetupState {
    SetupPresenter.state(
      SetupFacts(
        sharing: handler.echo.sharing,
        handingOver: handler.echo.handingOver,
        problem: handler.echo.problem,
        name: handler.echo.ownName,
        directory: handler.echo.directory,
        canLook: handler.echo.canLook,
        hasLooked: handler.echo.hasLooked,
        looks: handler.echo.looks,
        tailscaleInstalled: handler.configuration.hasTailscale,
        permissions: handler.permissions.states,
        pictureBlocked: handler.echo.host.pictureBlocked,
        asked: handler.preferences.asked,
        macOS: handler.configuration.macOS,
        reopening: handler.echo.isClosed
      )
    )
  }
}
