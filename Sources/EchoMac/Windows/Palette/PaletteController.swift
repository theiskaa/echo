import AppKit
import EchoFront
import EchoUI
import SwiftUI

/// The command palette over the main window: ⌘K opens it from the list of Macs and while watching, ⌃⌘K while
/// controlling, as ⌘K is the other Mac's then, and so does View › Actions. It lists the main menu's own actions
/// for the visit and Echo, each with its menu key, the actions run lately first. While it is open the main
/// window isn't key, so nothing typed in it reaches the other Mac. A row run closes it and runs through the menu's own
/// path once it is gone, with the main window key again, only if it still runs then. Esc, ⌘K, a click beside the
/// panel, or Echo or the palette losing the keys closes it.
final class PaletteController {
  private let echo: EchoController
  private let preferences: Preferences
  private let actions: MainMenuActions
  private let showDisplay: (UInt32) -> Void
  private let covered: () -> Bool
  private let host: () -> NSWindow?
  private let holdInput: (Bool) -> Void
  private let hosting: NSHostingView<PaletteOverlay>
  private let window: PaletteWindow
  private var session = PaletteSession()
  // From the palette's open until it is gone: its draw following the visit, and the watches that close or move it.
  private var drawing: Following?
  private var watches: [any NSObjectProtocol] = []

  /// Creates the palette, closed.
  ///
  /// - Parameters:
  ///   - echo: The app's state, with the visit open.
  ///   - preferences: The control shortcut, and the actions run lately, which it keeps.
  ///   - actions: The main menu's own items, which its rows run.
  ///   - showDisplay: Shows another of the Mac's displays, as the window's picker does.
  ///   - covered: Whether something of Echo's is over the picture: the sidebar or the switch prompt.
  ///   - host: The main window, once it is made.
  ///   - holdInput: Holds the picture's input, or lets it go, so the main window keyed again as the palette leaves
  ///     resumes control only once the row run has changed what the visit shows.
  init(
    echo: EchoController,
    preferences: Preferences,
    actions: MainMenuActions,
    showDisplay: @escaping (UInt32) -> Void,
    covered: @escaping () -> Bool,
    host: @escaping () -> NSWindow?,
    holdInput: @escaping (Bool) -> Void
  ) {
    self.echo = echo
    self.preferences = preferences
    self.actions = actions
    self.showDisplay = showDisplay
    self.covered = covered
    self.host = host
    self.holdInput = holdInput
    hosting = NSHostingView(rootView: PaletteOverlay(state: nil) { _ in })
    hosting.sizingOptions = []
    window = PaletteWindow(content: hosting)
    window.setAccessibilityTitle(PaletteWords.title)
    window.resigned = { [weak self] in
      self?.answer(.close)
    }
  }

  /// Whether the palette's item applies: while the main window is key and no page of the introduction has it, or the
  /// palette is open, which its key closes.
  var applies: Bool {
    session.isOpen || (host()?.isKeyWindow == true && !preferences.isIntroducing)
  }

  /// The palette's key now: ⌘K, or ⌃⌘K while the keys go to the other Mac. Read from the visit, so a menu following
  /// it hears each change.
  var chord: MenuChord {
    PaletteShortcut.chord(showsKeys: showsKeys)
  }

  /// Opens the palette over the main window while it is key, or closes it if it is open; not while it is leaving, nor
  /// over the introduction.
  func toggle() {
    if session.isOpen {
      answer(.close)
      return
    }
    guard !session.holds, !preferences.isIntroducing, let host = host(), host.isKeyWindow else {
      return
    }
    session.toggle(heard: .zero)
    show(over: host)
  }

  /// Does what the person did in the palette.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: PaletteEvent) {
    switch event {
    case .query(let query):
      session.type(query)
    case .typing(let typing):
      session.focus(typing)
    case .run(let action):
      session.run(running(action))
    case .runChosen:
      session.run(running(state?.chosen))
    case .step(let step):
      guard let shown = state else {
        return
      }
      session.chosen = PalettePresenter.chosen(after: shown, step: step)
    case .escape:
      session.escape()
    case .close:
      session.close()
    case .appeared:
      session.appeared()
      return
    case .dismissed:
      finish(session.dismissed())
      return
    }
    finish(session.settled())
  }

  // The palette as it draws, while open.
  private var state: PaletteState? {
    guard session.isOpen else {
      return nil
    }
    return PalettePresenter.state(facts(query: session.query))
  }

  /// The rows it lists now with nothing typed.
  var rows: [PaletteRow] {
    PalettePresenter.state(facts(query: ""))
      .rows
  }

  // What the palette is drawn from, with what is typed.
  private func facts(query: String) -> PaletteFacts {
    PaletteFacts(
      here: .mac,
      visit: visit,
      items: nil,
      looking: echo.canLook ? echo.isLooking : nil,
      addsMac: !actions.pairingShows(),
      shortcut: preferences.controlShortcut,
      showsKeys: showsKeys,
      recents: preferences.paletteRecents,
      query: query,
      chosen: session.chosen,
      typing: session.typing,
      hardwareKeyboard: true
    )
  }

  // Echo's own items show their keys but while the keys are the other Mac's. Read from what the window shows, so a
  // menu following it hears each change.
  private var showsKeys: Bool {
    !InputRoute.keysAreTheirs(echo.viewer?.visit.shown?.chrome, covered: covered())
  }

  // The visit under the palette, while one is under way.
  private var visit: PaletteVisit? {
    guard let visit = echo.viewer?.visit, let shown = visit.shown, !shown.ended,
      let standing = visit.paletteStanding, let leave = visit.leaveTitle
    else {
      return nil
    }
    let menu = visit.menu
    return PaletteVisit(
      name: shown.chrome.name,
      standing: standing,
      viewer: menu,
      between: menu.zoom.between,
      displays: shown.chrome.displays,
      displayIDs: shown.chrome.displayIDs,
      shownDisplay: shown.chrome.shownDisplay,
      leave: leave
    )
  }

  // The window over the main one, in its look, taking the keys; drawn as the visit changes until it is gone. It
  // follows the main window's size, and closes as Echo stops being active.
  private func show(over host: NSWindow) {
    window.appearance = host.appearance
    window.setFrame(host.frame, display: false)
    host.addChildWindow(window, ordered: .above)
    window.makeKeyAndOrderFront(nil)
    let center = NotificationCenter.default
    watches = [
      center.addObserver(forName: NSWindow.didResizeNotification, object: host, queue: .main) { [weak self] _ in
        MainActor.assumeIsolated {
          self?.window.setFrame(host.frame, display: true)
        }
      },
      center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) {
        [weak self] _ in
        MainActor.assumeIsolated {
          self?.answer(.close)
        }
      },
    ]
    drawing = follow { [weak self] in
      self?.state
    } apply: { [weak self] in
      self?.draw($0)
    }
  }

  private func draw(_ state: PaletteState?) {
    session.drew(lit: state?.chosen)
    hosting.rootView = PaletteOverlay(state: state) { [weak self] in
      self?.answer($0)
    }
  }

  // Drawn anew while the palette is open or leaving; once it is gone, its window goes, and the main window has the keys
  // back if the palette still had them, not when another window or app took them. The row run, if any, runs then,
  // only with the main window key. The picture's input is held meanwhile, so control never resumes, nor what was
  // copied here goes, under a row that gives it back.
  private func finish(_ run: PaletteRun?) {
    guard !session.holds else {
      draw(state)
      return
    }
    guard drawing != nil else {
      return
    }
    drawing?.stop()
    drawing = nil
    watches.forEach(NotificationCenter.default.removeObserver)
    watches = []
    draw(nil)
    let host = host()
    let hadKeys = window.isKeyWindow
    host?.removeChildWindow(window)
    window.orderOut(nil)
    guard hadKeys, let host, host.isVisible else {
      return
    }
    holdInput(true)
    defer { holdInput(false) }
    host.makeKey()
    if let run, host.isKeyWindow {
      perform(run)
    }
  }

  // The run of the row shown with an action, if it runs now.
  private func running(_ action: PaletteAction?) -> PaletteRun? {
    state.flatMap { PaletteRun(action, among: $0.rows) }
  }

  // A row run as the palette left, once it is gone: only if it still runs now, as it was named when run.
  private func perform(_ run: PaletteRun) {
    guard run.runs(among: rows) else {
      return
    }
    preferences.paletteRecents = PaletteRecents.noting(run.action, in: preferences.paletteRecents)
    if case .showDisplay(let id) = run.action {
      showDisplay(id)
    } else {
      actions.run(palette: run.action)
    }
  }
}
