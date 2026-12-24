import AppKit
import EchoFront
import EchoHost
import EchoUI
import EchoWire
import SwiftUI

/// The Settings window, in the main window's style: the sidebar and the page in one hosting view under a title band an
/// empty unified toolbar makes, so the window buttons sit level with the sidebar's toggle and the title band's words.
/// Made once and shown again on request. While it is open, its permissions follow macOS.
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
  /// What Settings keeps of its own.
  private(set) var session = SettingsSession()
  /// The sheet that pairs an iPhone or iPad, made with the window it shows over.
  private(set) var pairCode: PairCodeController?
  // What Sound on a remembered Mac does, by the rule the banner's answer follows too.
  private let hear: HearPress
  // What Unlock on a remembered device does: on only by the person's own press, or with the owner's confirmation.
  private let unlock: UnlockPress
  // Where the window's place is kept between launches: a fixed name, not the title, which a language changes.
  private static let placeName = "Settings"

  /// Creates Settings' window, not yet shown.
  ///
  /// - Parameters:
  ///   - handler: What Settings does with the person's choices, as the introduction and the banner do.
  ///   - hidden: Echo's windows the picture this Mac shares leaves out, as the sheet that pairs an iPhone or iPad is.
  ///   - presence: Whether the person is at this Mac.
  init(handler: SettingsHandler, hidden: HiddenWindows, presence: Presence) {
    self.handler = handler
    hear = HearPress(echo: handler.echo)
    unlock = UnlockPress(echo: handler.echo)
    let state = Self.state(handler, session: SettingsSession(), pairCode: nil, left: .zero)
    hosting = NSHostingView(rootView: SettingsView(state: state) { _ in })
    window = NSWindow(
      contentRect: NSRect(origin: .zero, size: SettingsLayout.size),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: true
    )
    super.init()
    // The title is for the Window menu and the app switcher; the title band says the section's name.
    window.title = SettingsWords.title
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.titlebarSeparatorStyle = .none
    window.toolbar = bar
    window.toolbarStyle = .unified
    // The window keeps its width and grows taller, as System Settings'; the content fills it.
    hosting.sizingOptions = []
    // As the main window's: a page that scrolls would reach up over the title band and take its buttons' clicks.
    hosting.safeAreaRegions = []
    window.contentMinSize = CGSize(width: SettingsLayout.size.width, height: SettingsLayout.leastHeight)
    window.contentMaxSize = CGSize(width: SettingsLayout.size.width, height: .greatestFiniteMagnitude)
    window.contentView = hosting
    window.isReleasedWhenClosed = false
    // Over a visit in full screen on the Space the person is on, rather than taking them back to the desktop's.
    window.collectionBehavior = [.fullScreenAuxiliary, .moveToActiveSpace]
    window.delegate = self
    // Centred the first time; after that it opens where the person left it, this launch and the next.
    window.center()
    window.setFrameAutosaveName(Self.placeName)
    // A place kept by an earlier Settings keeps its origin and its height; its width is always Settings' own.
    let height = window.contentRect(forFrameRect: window.frame).height
    window.setContentSize(CGSize(width: SettingsLayout.size.width, height: max(height, SettingsLayout.leastHeight)))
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

  /// Brings Settings to the front at Sharing, with the code an iPhone or iPad scans to pair on its sheet.
  func showPairCode() {
    show(section: .sharing)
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
      keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
        self?.answer(event) == true ? nil : event
      }
    } else {
      redraw()
    }
    if !window.isVisible {
      // Laid out and drawn before it shows, with the buttons where they stand, so it never comes on screen half drawn.
      measureButtons()
      window.contentView?.layoutSubtreeIfNeeded()
      window.displayIfNeeded()
    }
    NSApplication.shared.activate()
    window.makeKeyAndOrderFront(nil)
    // On screen, AppKit has placed the buttons for good.
    measureButtons()
  }

  /// Whether the sidebar shows, which the View menu's item says while Settings is key; nil while it isn't.
  var sidebarShown: Bool? {
    window.isKeyWindow ? session.sidebar == .shown : nil
  }

  /// Hides the sidebar, or shows it, from the toggle, the View menu or ⌃⌘S.
  func toggleSidebar() {
    session.toggleSidebar()
    redraw()
  }

  /// The section shown and whether there is one above and below it, which the View menu's Settings items say while
  /// Settings is key; nil while it isn't.
  var menu: SettingsMenuState? {
    guard window.isKeyWindow else {
      return nil
    }
    return SettingsMenuState(
      section: session.section,
      hasPrevious: session.previous != nil,
      hasNext: session.next != nil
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
  /// section, the previous and next one, the search, the sidebar and this Mac's name and icon are the session's; the
  /// sheet that pairs an iPhone or iPad is its controller's; Sound is this window's, which reads the press; the rest
  /// are the app's, as from the introduction and the banner.
  ///
  /// - Parameter event: What they did.
  func send(_ event: SettingsEvent) {
    switch event {
    case .choose(let section):
      apply(session.turn(to: section))
      redraw()
    case .toggleSidebar:
      toggleSidebar()
    case .search(let query):
      session.query = query
      redraw()
    case .previous, .next:
      apply(session.step(next: event == .next))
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
      letHear(row, allows: allows)
    case .letUnlock(let row, let allows):
      letUnlock(row, allows: allows)
    case .share(let on):
      handler.handle(event, from: .settings)
      if on {
        pairCode?.startOver()
      }
    case .newMacsControl, .allow, .reopen, .openAtLogin, .forget, .forgetOpened, .picture, .checksForUpdates,
      .systemShortcuts, .zoomToType, .recordShortcut, .resetShortcut, .getTailscale, .openTailscale, .showInFinder,
      .openLoginItems:
      handler.handle(event, from: .settings)
    }
  }

  // Sound on a remembered Mac, by the rule the banner's answer follows too.
  private func letHear(_ row: String, allows: Bool) {
    // Read first, while AppKit is still handling the click or key that ran the switch, if one did.
    let origin = PressOrigin.now(in: window)
    let echo = handler.echo
    guard let mac = echo.macs.mac(row: row) else {
      return
    }
    let name = echo.looks.look(of: mac)
      .shownName(own: mac.name)
    hear.answer(mac.key, name: name, allows: allows, from: origin)
  }

  // Unlock on a remembered device: the press is read first, while AppKit is still handling the click or key that ran
  // the switch, if one did.
  private func letUnlock(_ row: String, allows: Bool) {
    let origin = PressOrigin.now(in: window)
    let echo = handler.echo
    guard let mac = echo.macs.mac(row: row) else {
      return
    }
    let name = echo.looks.look(of: mac)
      .shownName(own: mac.name)
    unlock.answer(mac.key, name: name, allows: allows, from: origin)
  }

  // Where the window buttons end (``NSWindow/buttonsEnd``), which the toggle and the title band's words keep clear of.
  private func measureButtons() {
    guard let buttons = window.buttonsEnd, buttons != session.windowButtons else {
      return
    }
    session.windowButtons = buttons
    redraw()
  }

  // The keys Settings answers itself while it is key (``SettingsKeys``): ⌘1 to ⌘N, ⌘[ and ⌘] even while a field takes
  // the keys, ↑ and ↓ while none does. A sheet over it is key in its place, so they wait while it is up. Whether it is
  // key decides, not the window a key names: one typed while the search field has the keys doesn't name this window,
  // and went on to the field.
  private func answer(_ event: NSEvent) -> Bool {
    guard
      window.isKeyWindow,
      let answer = SettingsKeys.event(
        keyCode: event.keyCode,
        characters: event.charactersIgnoringModifiers,
        modifiers: Modifiers(event.modifierFlags),
        typing: window.firstResponder is NSText,
        recording: handler.shortcut.isRecording
      )
    else {
      return false
    }
    send(answer)
    return true
  }

  // Another window taking the keys stops a recording, so a shortcut typed there is that window's.
  func windowDidResignKey(_ notification: Notification) {
    handler.shortcut.stop()
  }

  func windowWillClose(_ notification: Notification) {
    pairCode?.windowClosed()
    hear.stop()
    unlock.stop()
    apply(session.keepEdit())
    following?.stop()
    following = nil
    if let activation {
      NotificationCenter.default.removeObserver(activation)
    }
    activation = nil
    if let keys {
      NSEvent.removeMonitor(keys)
    }
    keys = nil
    handler.permissions.end()
  }

  private static func state(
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
      reopening: echo.reopening,
      handingOver: echo.handingOver,
      version: (handler.configuration.version, handler.configuration.build),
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
