import AppKit
import EchoFront
import EchoHost
import EchoLink
import EchoUI
import EchoWire
import SwiftUI

/// The Settings window: the sidebar and the chosen section's page in one hosting view, under a title band an empty
/// unified toolbar makes, so the window buttons sit level with the page's name. One size on every page. Made once and
/// shown again on request. While it is open, its permissions follow macOS.
final class SettingsController: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private let hosting: NSHostingView<SettingsView>
  // What the window draws now, once it has been drawn, which the countdown on the sheet writes its time into.
  private var drawn: SettingsState?
  private let handler: SettingsHandler
  // Only for its title band, which places the window buttons as the main window's.
  private let bar = NSToolbar()
  private var following: Following?
  private var activation: (any NSObjectProtocol)?
  private var keys: Any?
  private var menus: (any NSObjectProtocol)?
  // When the last of Echo's menus opened, by the clock events are stamped with, which what chose its item came after.
  private var menuOpened: TimeInterval?
  /// What Settings keeps of its own.
  private(set) var session = SettingsSession()
  /// The sheet that pairs an iPhone or iPad, made with the window it shows over.
  private(set) var pairCode: PairCodeController?
  // What Sound on a remembered Mac does, by the rule the banner's answer follows too.
  private let hear: LeavePress
  // What Unlock on a remembered device does: on only by the person's own press, or with the owner's confirmation.
  private let unlock: LeavePress
  // Where the window's place is kept between launches: a fixed name, not the title, which a language changes.
  private static let placeName = "Settings"

  /// Creates Settings' window, not yet shown.
  ///
  /// - Parameters:
  ///   - handler: What Settings does with the person's choices, as the introduction and the banner do.
  ///   - hidden: Echo's windows the picture this Mac shares leaves out, as the sheet that pairs an iPhone or iPad is.
  ///   - presence: Whether the person is at this Mac.
  ///   - confirm: Asks macOS to confirm the owner, as ``LeavePress`` does; macOS's own dialog unless given.
  init(
    handler: SettingsHandler,
    hidden: HiddenWindows,
    presence: Presence,
    confirm: @escaping (String) async -> Bool = { await OwnerCheck.confirm($0) }
  ) {
    self.handler = handler
    hear = LeavePress(.hear, echo: handler.echo, confirm: confirm)
    unlock = LeavePress(.unlock, echo: handler.echo, confirm: confirm)
    let state = Self.state(handler, session: SettingsSession(), pairCode: nil, left: .zero)
    hosting = NSHostingView(rootView: SettingsView(state: state) { _ in })
    window = NSWindow(
      contentRect: NSRect(origin: .zero, size: SettingsLayout.window),
      styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
      backing: .buffered,
      defer: true
    )
    super.init()
    // The title is for the Window menu and the app switcher; the title band says the page's name.
    window.title = SettingsWords.title
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.titlebarSeparatorStyle = .none
    window.toolbar = bar
    window.toolbarStyle = .unified
    // The window decides its size, and the content fills it.
    hosting.sizingOptions = []
    // As the main window's: a page that scrolls would reach up over the title band and take its buttons' clicks.
    hosting.safeAreaRegions = []
    window.contentView = hosting
    window.isReleasedWhenClosed = false
    // Over a visit in full screen on the Space the person is on, rather than taking them back to the desktop's.
    window.collectionBehavior = [.fullScreenAuxiliary, .moveToActiveSpace]
    window.delegate = self
    // Centred the first time; after that it opens where the person left it, this launch and the next. A window that
    // can't be resized takes only the place back, so an earlier Settings' size never comes with it.
    window.center()
    window.setFrameAutosaveName(Self.placeName)
    pairCode = PairCodeController(
      sharing: .live(handler.echo, presence: presence),
      hidden: hidden,
      sheet: .over(window),
      press: AllowPress(echo: handler.echo)
    ) { [weak self] in
      self?.drawCountdown()
    } changed: { [weak self] in
      self?.redraw()
    }
  }

  /// Brings Settings to the front at Devices, with the code an iPhone or iPad scans to pair on its sheet.
  func showPairCode() {
    show(section: .macs)
    pairCode?.show()
  }

  /// Brings the window to the front.
  ///
  /// - Parameter section: The section to turn to; nil keeps the one the person left it on.
  func show(section: SettingsSection? = nil) {
    if let section {
      apply(session.turn(to: section))
    }
    if following == nil {
      following = follow { [weak self, handler] in
        Self.state(
          handler,
          session: self?.session ?? SettingsSession(),
          pairCode: self?.pairCode?.session,
          left: self?.pairCode?.left ?? .zero
        )
      } apply: { [weak self] state in
        // What it follows changes more often than what it shows, as an open Mac's stats do.
        if let self, state != drawn {
          draw(state)
        }
      }
      handler.permissions.begin()
      handler.loginItem.refresh()
      // Open at Login may change in System Settings meanwhile: read again whenever Echo comes back.
      activation = NotificationCenter.default.addObserver(
        forName: NSApplication.didBecomeActiveNotification,
        object: nil,
        queue: .main
      ) { [loginItem = handler.loginItem] _ in
        MainActor.assumeIsolated { loginItem.refresh() }
      }
      menus = NotificationCenter.default.addObserver(
        forName: NSMenu.didBeginTrackingNotification,
        object: nil,
        queue: nil
      ) { [weak self] _ in
        MainActor.assumeIsolated { self?.menuOpened = ProcessInfo.processInfo.systemUptime }
      }
      keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
        self?.answer(event) == true ? nil : event
      }
    } else {
      redraw()
    }
    if !window.isVisible {
      // Laid out and drawn before it shows, so it never comes on screen half drawn.
      window.contentView?.layoutSubtreeIfNeeded()
      window.displayIfNeeded()
    }
    NSApplication.shared.activate()
    window.makeKeyAndOrderFront(nil)
  }

  /// What the View menu shows of Settings while it is key; nil while it isn't.
  var menuWhileKey: SettingsMenuState? {
    guard window.isKeyWindow else {
      return nil
    }
    return SettingsMenuState(
      section: session.section,
      canGoBack: session.canGoBack,
      canGoForward: session.canGoForward
    )
  }

  private func draw(_ state: SettingsState) {
    drawn = state
    hosting.rootView = SettingsView(state: state) { [weak self] in
      self?.send($0)
    }
  }

  private func redraw() {
    draw(Self.state(handler, session: session, pairCode: pairCode?.session, left: pairCode?.left ?? .zero))
  }

  private func drawCountdown() {
    if let drawn {
      draw(SettingsPresenter.counted(drawn, left: pairCode?.left ?? .zero))
    }
  }

  // Keeps this Mac's name and icon as the session ended changing them, then lets a shortcut being recorded go.
  private func apply(_ effects: SettingsSession.Effects) {
    if let kept = effects.keep {
      handler.echo.send(kept.keeping)
    }
    if effects.stopsRecording {
      handler.shortcut.stop()
    }
  }

  /// Does what the person did in Settings, its keys and the View menu's items too. Each event has one recipient: the
  /// section and this Mac's name and icon are the session's; the sheet that pairs an iPhone or iPad is its
  /// controller's; Sound and Unlock are this window's, which reads the press; the rest are the app's, as from the
  /// introduction and the banner.
  ///
  /// - Parameter event: What they did.
  func send(_ event: SettingsEvent) {
    switch event {
    case .choose(let section):
      apply(session.turn(to: section))
      redraw()
    case .back:
      apply(session.goBack())
      redraw()
    case .forward:
      apply(session.goForward())
      redraw()
    case .editThisMac:
      let echo = handler.echo
      apply(session.keepEdit())
      session.editing = MacEdit(.thisDevice, place: .onRow, own: echo.ownName, look: echo.looks.thisDevice)
      redraw()
    case .editor(let change):
      apply(session.edit(change))
      redraw()
    case .showPairCode:
      pairCode?.ask()
    case .closePairCode:
      pairCode?.close()
    case .answerScan(let answer):
      pairCode?.answer(answer)
    case .letHear(let row, let allows):
      answer(row) { [hear] in hear.answer($0, name: $1, allows: allows, from: $2) }
    case .letUnlock(let row, let allows):
      answer(row) { [unlock] in unlock.answer($0, name: $1, allows: allows, from: $2) }
    case .share(let on):
      handler.handle(event, from: .settings)
      if on {
        pairCode?.startOver()
      }
    case .newMacsControl, .allow, .changePermission, .reopen, .openAtLogin, .forget, .forgetOpened, .picture,
      .checkForUpdates, .checksForUpdates, .statusColor, .startInControl, .systemShortcuts, .zoomToType,
      .recordShortcut, .resetShortcut, .getTailscale, .openTailscale, .showInFinder, .openLoginItems:
      handler.handle(event, from: .settings)
    }
  }

  // Sound or Unlock in a remembered device's menu: the press is read first, while AppKit still has the click or key
  // that chose it, if one did.
  private func answer(_ row: String, with press: (KeyHash, String, PressOrigin) -> Void) {
    let origin = PressOrigin.now(inMenuOf: window, openedAt: menuOpened)
    let echo = handler.echo
    guard let mac = echo.macs.mac(row: row) else {
      return
    }
    let name = echo.looks.look(of: mac)
      .shownName(own: mac.name)
    press(mac.key, name, origin)
  }

  // The keys Settings answers itself while it is key (``SettingsKeys``). A sheet over it, or the name's editor, is key
  // in its place, so they wait while one is up.
  private func answer(_ event: NSEvent) -> Bool {
    guard
      window.isKeyWindow,
      let does = SettingsKeys.event(
        keyCode: event.keyCode,
        characters: event.charactersIgnoringModifiers,
        modifiers: Modifiers(event.modifierFlags),
        shown: session.section,
        recording: handler.shortcut.isRecording,
        pageHasKeys: pageHasKeys
      )
    else {
      return false
    }
    send(does)
    return true
  }

  // Whether a control of the page has the keys. At rest the window's first responder is the window or the hosting
  // view. With Keyboard Navigation on, a control reached with Tab makes it the control's own view, as a switch's, or
  // the view SwiftUI keeps in the key loop at the control's place (a `KeyViewProxy`, measured on macOS 27.0). One in
  // the sidebar isn't the page's, so the arrows still turn the page from there.
  private var pageHasKeys: Bool {
    guard let view = window.firstResponder as? NSView, view !== hosting else {
      return false
    }
    return view.convert(view.bounds, to: hosting).midX > SettingsLayout.sidebarWidth
  }

  // Another window taking the keys stops a recording, so a shortcut typed there is that window's.
  func windowDidResignKey(_ notification: Notification) {
    handler.shortcut.stop()
  }

  // A question or a sheet keeps its app from quitting unless told otherwise, and Reopen and an update quit Echo.
  func window(_ window: NSWindow, willPositionSheet sheet: NSWindow, using rect: NSRect) -> NSRect {
    sheet.preventsApplicationTerminationWhenModal = false
    return rect
  }

  /// Keeps this Mac's name and icon as they show in their editor, if it is open, as Settings closes or Echo quits.
  func keepEdit() {
    apply(session.keepEdit())
  }

  func windowWillClose(_ notification: Notification) {
    pairCode?.windowClosed()
    hear.stop()
    unlock.stop()
    keepEdit()
    following?.stop()
    following = nil
    if let activation {
      NotificationCenter.default.removeObserver(activation)
    }
    activation = nil
    if let menus {
      NotificationCenter.default.removeObserver(menus)
    }
    menus = nil
    if let keys {
      NSEvent.removeMonitor(keys)
    }
    keys = nil
    handler.permissions.end()
  }

  // What Settings shows now, over what the app holds.
  static func state(
    _ handler: SettingsHandler,
    session: SettingsSession,
    pairCode: PairCodeSession?,
    left: Duration
  ) -> SettingsState {
    let echo = handler.echo
    let facts = SettingsFacts(
      sharing: echo.sharing,
      name: echo.ownName,
      macs: echo.macs,
      openHere: echo.macs.first { echo.leaves(row: $0.rowID) }?.rowID,
      looks: session.editing?.shown(over: echo.looks) ?? echo.looks,
      preferences: handler.preferences.values,
      recording: handler.shortcut.isRecording,
      typed: handler.shortcut.last,
      permissions: handler.permissions.states,
      pictureBlocked: echo.host.pictureBlocked,
      openAtLogin: handler.loginItem.isOn,
      openAtLoginFailed: handler.loginItem.failed,
      openAtLoginWaits: handler.loginItem.waits,
      canLook: echo.canLook,
      problem: echo.problem,
      reopening: echo.isClosed,
      handingOver: echo.handingOver,
      version: handler.configuration.version,
      updates: handler.configuration.updateSource != nil,
      macOS: handler.configuration.macOS,
      pairCode: pairCode,
      request: echo.host.request,
      choice: echo.prompt,
      left: left
    )
    return SettingsPresenter.state(session: session, facts: facts)
  }
}
