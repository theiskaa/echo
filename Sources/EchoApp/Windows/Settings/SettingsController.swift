import AppKit
import EchoFront
import EchoUI
import EchoWire
import SwiftUI

/// The Settings window, in the main window's style: the sidebar and the page in one hosting view under a title band an
/// empty unified toolbar makes, so the window buttons sit level with the sidebar's toggle and the title band's words.
/// Made once and shown again on request. While it is open, its permissions follow macOS.
final class SettingsController: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private let hosting: NSHostingView<SettingsView>
  private let handler: SettingsHandler
  // Only for its title band, which places the window buttons as the main window's.
  private let bar = NSToolbar()
  private var following: Following?
  private var activation: (any NSObjectProtocol)?
  private var keys: Any?
  private var session = SettingsSession()
  // The sheet that pairs an iPhone or iPad, made with the window it shows over.
  private var pairCode: PairCodeController?
  // What Sound on a remembered Mac does, by the rule the banner's answer follows too.
  private let hear: HearPress
  // Where the window's place is kept between launches: a fixed name, not the title, which a language changes.
  private static let placeName = "Settings"

  init(handler: SettingsHandler) {
    self.handler = handler
    hear = HearPress(echo: handler.echo)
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
      sharing: .live(handler.echo, presence: handler.presence),
      hidden: handler.hidden,
      sheet: .over(window),
      press: AllowPress(echo: handler.echo)
    ) { [weak self] in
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
    handler.echo.lookForMacs()
    if let section {
      turn(to: section)
    }
    if following == nil {
      following = follow { [weak self, handler] in
        Self.state(
          handler,
          session: self?.session ?? SettingsSession(),
          pairCode: self?.pairCode?.session,
          left: self?.pairCode?.left ?? .zero
        )
      } apply: { [weak self] in
        self?.draw($0)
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
    session.sidebar = session.sidebar == .hidden ? .shown : .hidden
    redraw()
  }

  /// The section shown and where back and forward go, which the View menu's Settings items say while Settings is key;
  /// nil while it isn't.
  var menu: SettingsMenuState? {
    guard window.isKeyWindow else {
      return nil
    }
    let history = session.history
    return SettingsMenuState(
      section: session.section,
      canGoBack: history.back != nil,
      canGoForward: history.forward != nil
    )
  }

  private func draw(_ state: SettingsState) {
    hosting.rootView = SettingsView(state: state) { [weak self] in
      self?.send($0)
    }
  }

  private func redraw() {
    draw(Self.state(handler, session: session, pairCode: pairCode?.session, left: pairCode?.left ?? .zero))
  }

  // Leaving a section ends what was under way in it: a name being changed is kept as it shows, as a click away from
  // the editor does, and a shortcut being recorded is let go. A section turned to is a visit back and forward pass
  // through.
  private func turn(to section: SettingsSection) {
    guard section != session.section else {
      return
    }
    leave()
    session.history.visit(section)
  }

  // Back or forward a section, where there is one, leaving the one shown as turning does.
  private func step(back: Bool) {
    guard (back ? session.history.back : session.history.forward) != nil else {
      return
    }
    leave()
    if back {
      session.history.goBack()
    } else {
      session.history.goForward()
    }
  }

  private func leave() {
    keepLook()
    handler.shortcut.stop()
  }

  // Keeps the name being changed as it shows, if one is.
  private func keepLook() {
    if let kept = MacEdit.answer(.save, to: &session.editing) {
      handler.echo.send(kept.keeping)
    }
  }

  /// Does what the person did in Settings, its keys and the View menu's items too. The section, back and forward, the
  /// search, the sidebar and this Mac's name and icon are this window's own; the rest is the handler's.
  ///
  /// - Parameter event: What they did.
  func send(_ event: SettingsEvent) {
    switch event {
    case .choose(let section):
      turn(to: section)
      redraw()
    case .toggleSidebar:
      toggleSidebar()
    case .search(let query):
      session.query = query
      redraw()
    case .back, .forward:
      step(back: event == .back)
      redraw()
    case .editThisMac:
      let echo = handler.echo
      keepLook()
      session.editing = MacEdit(.thisDevice, place: .onRow, own: echo.ownName, look: echo.looks.thisDevice)
      redraw()
    case .editor(let change):
      if let kept = MacEdit.answer(change, to: &session.editing) {
        handler.echo.send(kept.keeping)
      }
      redraw()
    case .showPairCode, .closePairCode, .allowScan, .denyScan:
      pairCode?.handle(event)
    case .letHear(let row, let allows):
      // Read first, while AppKit is still handling the click or key that ran the switch, if one did.
      let origin = PressOrigin.now(in: window)
      let echo = handler.echo
      guard let mac = echo.macs.mac(row: row) else {
        return
      }
      let name = echo.looks.look(of: mac)
        .shownName(own: mac.name)
      hear.answer(mac.key, name: name, allows: allows, from: origin)
    default:
      handler.handle(event, from: .settings)
    }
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
  // the keys, ↑ and ↓ while none does. A sheet over it is key in its place, so they wait while it is up.
  private func answer(_ event: NSEvent) -> Bool {
    guard
      event.window === window,
      let answer = SettingsKeys.event(
        keyCode: event.keyCode,
        characters: event.charactersIgnoringModifiers,
        modifiers: Modifiers(event.modifierFlags),
        typing: window.firstResponder is NSText,
        recording: handler.shortcut.isRecording,
        from: session.section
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
    keepLook()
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
      others: echo.otherMacs,
      looks: session.editing?.shown(over: echo.looks) ?? echo.looks,
      preferences: handler.preferences.values,
      recording: handler.shortcut.isRecording,
      typed: handler.shortcut.last,
      permissions: handler.permissions.states,
      openAtLogin: handler.loginItem.isOn,
      openAtLoginFailed: handler.loginItem.failed,
      openAtLoginWaits: handler.loginItem.waits,
      problem: echo.problem,
      reopening: echo.reopening,
      handingOver: echo.handingOver,
      version: (handler.configuration.version, handler.configuration.build),
      updates: handler.configuration.updateSource != nil,
      macOS: handler.configuration.macOS,
      pairCode: pairCode,
      request: echo.host.request,
      left: left
    )
    return SettingsPresenter.state(session: session, facts: facts)
  }
}
