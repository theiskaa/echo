import AppKit
import EchoFront
import EchoUI
import EchoWire
import SwiftUI

/// The main window: the sidebar and the card in one hosting view, under a title band an empty unified toolbar makes,
/// so the window buttons sit level with the card's header. A visit's picture shows on the card. It keeps the frame the
/// person gives it, this launch and the next, and puts Echo in the Dock while it is open. Its full screen is macOS's
/// own: with a picture on the stage, the picture takes the screen and the header rides in the title bar macOS slides
/// down with the menu bar (``FullScreenBarAccessory``).
final class MainWindow: NSWindow, NSWindowDelegate {
  /// Where the window's frame is kept between launches.
  static let placeName = "EchoMain"

  /// The window's state and what the person does in it.
  let controller: MainController
  /// The picture a visit shows on the card.
  let pane: PicturePane
  private let hosting: NSHostingView<MainRoot>
  // One for the window's life, so its header is handed the very same at every draw (`CardHeader.send`).
  private let send: (MainWindowEvent) -> Void
  // Where the splash is: held from the window's making, and none once it is over.
  private var splash: SplashRun
  private let updates: UpdateController
  private let updateCard = CornerCardView()
  private var updateFollowing: Following?
  private let stage: PictureStage
  // Kept in every layout: taken off for full screen, it would leave a plain title bar after leaving.
  private let bar = NSToolbar()
  // In full screen with a picture taking the screen, the header and the toggle ride in the title bar.
  private lazy var fullScreenBar = FullScreenBarAccessory(
    window: self,
    state: controller.state,
    send: send,
    heightChanged: { [weak self] in self?.controller.measureFullScreenBar($0) }
  )
  private var following: Following?
  /// Whether the window is open, minimised included.
  private(set) var isPresented = false
  // A title bar that stays in full screen shows as the layout rect falling short of the content.
  private var layoutRectObservation: NSKeyValueObservation?
  /// The window's own frames: the one from before a visit, and the one it is moving to.
  var frames = WindowFrames()
  /// The window on its way out of full screen, to the frame it goes to.
  var exitMotion: WindowMotion?
  /// The window on its way to a frame on the sidebar's spring, as it takes a picture's shape or goes back.
  private(set) lazy var slider = WindowSlider(self, refreshes: refreshes, reduceMotion: reduceMotion)
  /// The screen's refreshes the window moves on.
  let refreshes: ScreenRefreshes
  /// Whether Reduce Motion is on, read as each move sets off.
  let reduceMotion: @MainActor @Sendable () -> Bool
  /// How many moves that fit the window to its picture are on their way: the picture's size is held from the first
  /// to the last.
  var fitting = 0

  /// Creates the window, unseen.
  ///
  /// - Parameters:
  ///   - controller: The window's state and what the person does in it.
  ///   - pane: The picture a visit shows on the card, which the window hosts.
  ///   - updates: The check or download shown in the corner.
  ///   - splash: Whether the splash plays over it the first time it shows.
  ///   - refreshes: The screen's refreshes the window moves on.
  ///   - reduceMotion: Whether Reduce Motion is on.
  init(
    controller: MainController,
    pane: PicturePane,
    updates: UpdateController,
    splash: Bool,
    refreshes: ScreenRefreshes,
    reduceMotion: @escaping @MainActor @Sendable () -> Bool
  ) {
    self.refreshes = refreshes
    self.reduceMotion = reduceMotion
    self.updates = updates
    self.controller = controller
    self.pane = pane
    let stage = PictureStage(pane: pane)
    self.stage = stage
    let send: (MainWindowEvent) -> Void = { [weak controller] in controller?.send($0) }
    self.send = send
    let run = splash ? SplashRun.held : .none
    self.splash = run
    hosting = NSHostingView(rootView: MainRoot(state: controller.state, stage: stage, splash: run, send: send))
    super.init(
      contentRect: NSRect(origin: .zero, size: MainLayout.openingSize(screen: NSScreen.main?.visibleFrame.size)),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )
    // The title is for the Window menu and the app switcher alone.
    title = MainWords.windowTitle
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    titlebarSeparatorStyle = .none
    toolbar = bar
    toolbarStyle = .unified
    isReleasedWhenClosed = false
    // The system's zoom in and out as the window opens and closes; AppKit honours Reduce Motion.
    animationBehavior = .documentWindow
    collectionBehavior.insert(.fullScreenPrimary)
    contentMinSize = MainLayout.leastSize
    // The Window menu has its own item for it, there whether or not it is open.
    isExcludedFromWindowsMenu = true
    // The window keeps the size it is given; the content fills it.
    hosting.sizingOptions = []
    // The views keep clear of the title band themselves. AppKit gives a safe area under the toolbar too, and SwiftUI
    // stretches a ground, or a page that scrolls, up into one it touches: a message's ground lay unseen over the band's
    // buttons and took their clicks.
    hosting.safeAreaRegions = []
    // The update card stands over the content, beside the hosting view rather than in it, which owns its own subviews:
    // a plain view holds both.
    let root = NSView(frame: hosting.frame)
    hosting.autoresizingMask = [.width, .height]
    root.addSubview(hosting)
    root.addSubview(updateCard)
    contentView = root
    hosting.frame = root.bounds
    delegate = self
    layoutRectObservation = observe(\.contentLayoutRect) { [weak self] _, _ in
      MainActor.assumeIsolated {
        self?.measureBand()
      }
    }
    setFrameAutosaveName(Self.placeName)
    controller.resized(to: contentLayoutSize)
  }

  /// Brings the window forward: where the person left it, else centred; laid out and drawn before it shows, so it
  /// never comes on screen half drawn; deminiaturized if minimised.
  func present() {
    if !isPresented {
      // Whatever full screen was doing when the window last closed is over.
      endAnyScreenChange()
      if !setFrameUsingName(Self.placeName) {
        center()
      }
      controller.resized(to: contentLayoutSize)
      following = follow { [controller] in
        controller.state
      } apply: { [weak self] in
        self?.draw($0)
      }
      if splash == .none {
        followUpdates()
      }
      controller.presented()
      isPresented = true
    }
    if !isVisible {
      // Coming on screen, it looks for the other Macs; brought forward for a visit, it doesn't.
      controller.lookForMacs()
      measureButtons()
      contentView?.layoutSubtreeIfNeeded()
      displayIfNeeded()
    }
    if isMiniaturized {
      deminiaturize(nil)
    }
    DockPresence.settle(windowOpen: true)
    makeKeyAndOrderFront(nil)
    if splash == .held {
      // From here the person sees it, so it begins.
      splash = .runs
      draw(controller.state)
    }
    NSApplication.shared.activate()
    // On screen, AppKit has placed the buttons for good.
    measureButtons()
  }

  // The update card is a view over the content's, which the splash can't cover: it comes in once that is over.
  private func splashEnded() {
    splash = .none
    if isPresented, updateFollowing == nil {
      followUpdates()
    }
  }

  private func followUpdates() {
    updateFollowing = follow { [updates] in
      UpdatePresenter.card(updates.phase, warning: updates.warning)
    } apply: { [weak self] card in
      guard let self else { return }
      updateCard.show(card, primary: updates.primary, cancel: updates.dismiss)
      placeUpdateCard()
    }
  }

  // The keys the window answers itself (``MainKeys``), before the content sees them; a field typing keeps its keys. And
  // the second click on a Mac whose sidebar went with the first.
  override func sendEvent(_ event: NSEvent) {
    if event.type == .leftMouseDown, controller.clicked(count: event.clickCount) {
      return
    }
    guard event.type == .keyDown, (firstResponder as? NSText)?.isEditable != true else {
      super.sendEvent(event)
      return
    }
    if MainKeys.drops(keyCode: event.keyCode, isRepeat: event.isARepeat) {
      return
    }
    if let answer = answer(to: event) {
      controller.send(answer)
    } else {
      super.sendEvent(event)
    }
  }

  // What the window does with a key. Of the keys typed to a picture it asks only about Esc, so the rest go on at once.
  private func answer(to event: NSEvent) -> MainWindowEvent? {
    let modifiers = Modifiers(event.modifierFlags)
    if MainKeys.isEscape(event.keyCode, typing: event.characters, modifiers) {
      return MainKeys.escape(
        prompting: controller.prompting,
        overlayShown: controller.overlayShown,
        connecting: controller.connecting,
        isRepeat: event.isARepeat
      )
      .map(MainWindowEvent.main)
    }
    guard modifiers.isDisjoint(with: .chord), !controller.onStage else {
      return nil
    }
    return MainKeys.event(keyCode: event.keyCode, on: controller.state)
  }

  /// Places the update card in the window's bottom-trailing corner, above the picture's card where the two would meet.
  func placeUpdateCard() {
    guard let root = contentView else { return }
    updateCard.place(in: CornerCardPlace.area(in: root.bounds, above: pane.cardFrame(in: root)))
  }

  // A question or a sheet keeps its app from quitting unless told otherwise, and Reopen and an update quit Echo.
  func window(_ window: NSWindow, willPositionSheet sheet: NSWindow, using rect: NSRect) -> NSRect {
    sheet.preventsApplicationTerminationWhenModal = false
    return rect
  }

  func windowDidResize(_ notification: Notification) {
    placeUpdateCard()
    controller.resized(to: contentLayoutSize)
    // On the way into full screen or out of it, each size it is given is laid out at once (``settle()``).
    if !controller.session.fullScreen.hasLanded {
      settle()
    }
  }

  // The person takes the frame: a slide on its way lets go where the window is.
  func windowWillStartLiveResize(_ notification: Notification) {
    slider.release()
    controller.setResizing(true)
  }

  // The green button takes the frame, as a resize does.
  func windowShouldZoom(_ window: NSWindow, toFrame newFrame: NSRect) -> Bool {
    slider.release()
    return true
  }

  func windowDidEndLiveResize(_ notification: Notification) {
    controller.setResizing(false)
  }

  // The green button's size: the largest whose picture has the other Mac's shape, so Fit fills the card. The window
  // never takes that shape by itself.
  func windowWillUseStandardFrame(_ window: NSWindow, defaultFrame newFrame: NSRect) -> NSRect {
    guard let display = pane.display, let shape = WindowShape(display: display) else {
      return newFrame
    }
    return shape.frame(for: display, around: frames.resting(frame), within: newFrame)
  }

  func windowDidChangeOcclusionState(_ notification: Notification) {
    controller.setVisible(occlusionState.contains(.visible))
  }

  func windowDidBecomeKey(_ notification: Notification) {
    controller.keyChanged(isKey: true)
    settleEdges()
  }

  func windowDidResignKey(_ notification: Notification) {
    controller.keyChanged(isKey: false)
  }

  func windowWillMiniaturize(_ notification: Notification) {
    pane.isDrawnByMacOS = true
  }

  func windowDidDeminiaturize(_ notification: Notification) {
    pane.isDrawnByMacOS = false
  }

  // Closing during a visit ends it without asking, its let go first. The window is taken off the screen before the
  // visit ends, so it is back in the picture this Mac shares only once nothing of the other Mac's screen is in it.
  func windowWillClose(_ notification: Notification) {
    orderOut(nil)
    isPresented = false
    splash = .none
    // Control may still hold this Mac's menu bar away; and a change under way ends with the window, so it can't keep
    // the next visit's picture covered.
    controller.giveEdgesBack()
    endAnyScreenChange()
    // Off the screen it has no refreshes to move on: a move on its way ends here at the frame it was going to, and a
    // move the visit's end asks for is at once, so the frame kept for the next launch is never one half way.
    slider.finish()
    following?.stop()
    following = nil
    updateFollowing?.stop()
    updateFollowing = nil
    controller.closed()
    slider.finish()
    // What was drawn last stays until the next opening, and what moves in it would move on unseen: the rings of a Mac
    // being opened took 13% of a core, and the mark of a look, which goes on for the menu bar's panel, 22%.
    var rest = controller.state
    rest.sidebar.isLooking = false
    draw(rest)
    DockPresence.settle(windowOpen: false)
  }

  /// Draws `state`: the content, the picture taking the screen or not, and the bar in the title bar while a picture
  /// takes the screen.
  ///
  /// - Parameter state: What the window draws.
  func draw(_ state: MainState) {
    hosting.rootView = MainRoot(state: state, stage: stage, splash: splash, send: send) { [weak self] in
      self?.splashEnded()
    }
    pane.takeScreen(state.layout.stageTakesScreen)
    // While the stage takes the screen the window is dark, so the title bar's ground, the band round the window buttons
    // and the bar, is dark over the dark stage.
    let look = state.layout.stageTakesScreen ? NSAppearance(named: .darkAqua) : nil
    if appearance?.name != look?.name {
      appearance = look
    }
    fullScreenBar.show(state, landed: controller.session.fullScreen.hasLanded)
  }

  /// Where the window buttons end, measured (``NSWindow/buttonsEnd``): the toggle stands a gap after them.
  func measureButtons() {
    if let buttons = buttonsEnd {
      controller.setWindowButtons(buttons)
    }
  }

  /// The content's size in the window's frame now.
  var contentLayoutSize: CGSize {
    contentRect(forFrameRect: frame).size
  }
}
