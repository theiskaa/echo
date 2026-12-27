import AppKit
import EchoFront
import EchoHost

/// Makes the app's parts once, at launch or as something first needs them, and keeps them.
final class AppDelegate: NSObject, NSApplicationDelegate {
  /// The longest quitting waits for both sides to end properly; reopening waits as long.
  static let quitLimit = Duration.seconds(2)

  private var container: AppContainer?
  private var menuBar: MenuBarController?
  private var settings: Later<SettingsController>?
  private var approval: ApprovalController?
  private var banner: BannerController?
  private var note: GuardNoteController?
  private var posted: PostedInputGuard?
  private var handler: SettingsHandler?
  private var guide: Later<GuideController>?
  private var mainController: MainController?
  private var main: MainWindow?
  private var palette: PaletteController?
  private let undoneText = UndoneText()

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    // A name still being typed is kept, as when its window closes.
    settings?.made?.keepEdit()
    mainController?.keepLook()
    guard let container, !container.updates.handedOff else {
      return .terminateNow
    }
    let updating = container.updates.prepareToQuit()
    let echo = container.echo
    // Quitting waits for both sides to end properly, and for macOS to take a change just made to Open at Login, never
    // longer than the limit; then for an update to eject its disk image, or to give up installing and put the previous
    // Echo back, which is quick, never longer than an install may wait for the new version to open.
    firstOf(
      { [asking = handler?.loginItem.asking] in
        await echo.prepareToQuit()
        await asking?.value
      },
      orAfter: Self.quitLimit,
      then: {
        firstOf(
          { await updating?.value },
          orAfter: HandoffLaunch.openLimit,
          then: { sender.reply(toApplicationShouldTerminate: true) }
        )
      }
    )
    return .terminateLater
  }

  func applicationWillTerminate(_ notification: Notification) {
    HostService.switchOffWebTrees()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let configuration = Configuration.live()
    let handoff: Handoff?
    switch UpdateLaunch.register(configuration) {
    case .ordinary:
      handoff = nil
    case .handingOver(let registered):
      // The copy before runs on until this one is ready.
      handoff = registered
    case .quit:
      NSApplication.shared.terminate(nil)
      return
    }
    UpdateLaunch.begin(
      isAtLogin: { LoginLaunch.now },
      earlier: { handoff == nil ? OtherCopies.earlier(openedBy: configuration.openedBy) : nil },
      another: { OtherCopies.another(openedBy: configuration.openedBy) },
      recover: UpdateLaunch.isUnfinished(at: configuration.app) ? { await UpdateLaunch.recover(configuration) } : nil,
      start: { [self] atLogin, failure in
        start(configuration, handoff: handoff, atLogin: atLogin, recoveryFailure: failure)
      },
      quit: { NSApplication.shared.terminate(nil) }
    )
  }

  // Builds the app's parts and opens what the launch calls for; a copy that finished an update then says it is ready,
  // shut until it takes over.
  private func start(
    _ configuration: Configuration,
    handoff: Handoff?,
    atLogin: Bool,
    recoveryFailure: UpdateFailure?
  ) {
    let container = AppContainer(
      configuration: configuration,
      handingOver: handoff != nil,
      checkUpdates: checkUpdates,
      present: { [weak self] in self?.presentMain() },
      window: .main { [weak self] in self?.main },
      visit: { [weak self] in self?.container?.echo.viewer?.visit },
      openPalette: { [weak self] in self?.palette?.toggle() }
    )
    self.container = container
    HostService.switchOffWebTrees()
    if let recoveryFailure { container.updates.recoveryFailed(recoveryFailure) }
    follow { [updates = container.updates] in
      updates.phase.mustShow
    } apply: { [weak self] mustShow in
      if mustShow { self?.presentMain() }
    }
    let (handler, settings) = makeSettings(container)
    let controller = makeMain(container, handler: handler, settings: settings)
    guardInput(container, handler: handler)
    open(container, atLogin: atLogin)
    // Unstructured: first the menu bar item, once the window's first picture has gone to the screen: made before the
    // window, it held that back for 78 to 85 ms. A copy an update opened then says it is ready and takes over once the
    // copy before it has gone, or quits; tidying what earlier updates left then runs to its end on its own, off the
    // main thread.
    Task {
      menuBar = MenuBarController(
        echo: container.echo,
        permissions: container.permissions,
        macOS: configuration.macOS,
        router: router(container, handler: handler, settings: settings) { controller.open($0) }
      ) { [note] in
        note?.show(at: $0)
      }
      if let handoff {
        let echo = container.echo
        switch await UpdateLaunch.takeOver(
          handoff,
          configuration,
          takesOver: echo.takesOver,
          letGo: echo.letGoForReopen
        ) {
        case .quit:
          outsideTasks { NSApplication.shared.terminate(nil) }
          return
        case .start(let failure):
          if let failure { container.updates.recoveryFailed(failure) }
          echo.takeOver()
        }
      }
      await UpdateLaunch.tidy(configuration)
    }
  }

  // Check for Updates, from wherever it is asked.
  private var checkUpdates: () -> Void {
    { [weak self] in self?.checkForUpdates() }
  }

  // The permission guide and Settings, over what they share, each made the first time something needs it: made at every
  // launch, Settings' window alone held the main thread for 155 ms.
  private func makeSettings(_ container: AppContainer) -> (SettingsHandler, Later<SettingsController>) {
    let guide = Later { [weak self] in
      GuideController(
        echo: container.echo,
        permissions: container.permissions,
        preferences: container.preferences,
        configuration: container.configuration
      ) {
        self?.handler?.reopen()
      } bringBack: {
        self?.show($0)
      } openList: {
        NSWorkspace.shared.open($0)
      }
    }
    self.guide = guide
    let handler = SettingsHandler(
      echo: container.echo,
      preferences: container.preferences,
      permissions: container.permissions,
      loginItem: LoginItemState(.live),
      configuration: container.configuration,
      guide: guide,
      shortcut: ShortcutRecorder(preferences: container.preferences) { KeyCapture.macOSShortcuts() },
      checkForUpdates: checkUpdates,
      openList: { NSWorkspace.shared.open($0) }
    )
    self.handler = handler
    let settings = Later { [weak self] in
      let made = SettingsController(handler: handler, hidden: container.hidden, presence: container.presence)
      self?.showOneCode(made.pairCode)
      return made
    }
    self.settings = settings
    return (handler, settings)
  }

  // The main window's controller and the main menu, which reads and drives it.
  private func makeMain(
    _ container: AppContainer,
    handler: SettingsHandler,
    settings: Later<SettingsController>
  ) -> MainController {
    let echo = container.echo
    let controller = MainController(
      echo: echo,
      preferences: container.preferences,
      permissions: container.permissions,
      configuration: container.configuration,
      introduction: IntroductionController(
        echo: echo,
        preferences: container.preferences,
        permissions: container.permissions,
        configuration: container.configuration,
        presence: container.presence,
        clock: .live,
        settings: { handler.handle($0, from: .introduction) },
        checkUpdates: { [updates = container.updates] in updates.checkWhenOpened() }
      ),
      pane: container.pane,
      router: router(container, handler: handler, settings: settings) { echo.open($0) },
      toggleFullScreen: { [weak self] in self?.main?.toggleFullScreen(nil) }
    )
    mainController = controller
    var actions = MainMenuActions(
      main: controller,
      settings: settings,
      mainIsKey: { [weak self] in self?.main?.isKeyWindow == true },
      sheetIsKey: { [weak self] in self?.main?.attachedSheet?.isKeyWindow == true },
      checkUpdates: checkUpdates,
      showWindow: { [weak self] in self?.presentMain() }
    )
    let palette = PaletteController(
      echo: echo,
      preferences: container.preferences,
      actions: actions,
      showDisplay: { controller.send(.viewer(.showDisplay($0))) },
      covered: { [pane = container.pane] in pane.input.echoIsOver() },
      host: { [weak self] in self?.main },
      holdInput: { [pane = container.pane] in pane.input.held = $0 }
    )
    self.palette = palette
    actions.palette = palette.toggle
    actions.paletteApplies = { palette.applies }
    actions.paletteChord = { palette.chord }
    actions.openGuide = { [page = container.configuration.userGuide] in Self.open(page) }
    actions.openSupport = { [page = container.configuration.support] in Self.open(page) }
    NSApplication.shared.mainMenu = MainMenu.make(actions)
    #if DEBUG
      NSApplication.shared.mainMenu?.addItem(DebugMenu.make { echo.viewer?.holdLink(for: $0) })
    #endif
    return controller
  }

  // What the panel's buttons do, in the menu bar and in the main window's sidebar, which open a Mac's row each its
  // own way.
  private func router(
    _ container: AppContainer,
    handler: SettingsHandler,
    settings: Later<SettingsController>,
    open: @escaping (String) -> Void
  ) -> PanelRouter {
    PanelRouter(
      echo: container.echo,
      checkUpdates: checkUpdates,
      open: open,
      openSettings: { settings.now.show(section: $0) },
      addMac: { [weak self] in
        self?.presentMain()
        self?.mainController?.addMac()
      },
      openEcho: { [weak self] in self?.presentMain() },
      openPairCode: { settings.now.showPairCode() },
      settings: { handler.handle($0, from: .main) }
    )
  }

  // The prompt, the banner, and the guard that keeps posted input out of Echo's own windows, with its note.
  private func guardInput(_ container: AppContainer, handler: SettingsHandler) {
    approval = ApprovalController(echo: container.echo)
    banner = BannerController(handler: handler)
    let note = GuardNoteController { [echo = container.echo] in echo.name }
    self.note = note
    let person = container.pane.input.person
    let posted = PostedInputGuard(opening: container.echo.opening, own: person.came) { note.show(at: $0) }
    self.posted = posted
    // Armed for as long as this Mac is shared, so nothing posted slips into a menu as a session starts or ends, and
    // again as each session starts, which makes a tap missing before. A viewer allowed to control this Mac counts as
    // controlling it even while Accessibility is off for Echo here: its input goes again before that is told here.
    follow { [echo = container.echo] in
      (echo.mayPost, echo.host.viewerMayControl ? echo.host.viewerKey : nil)
    } apply: { mayPost, key in
      posted.arm(mayPost)
      person.viewed(by: key)
    }
  }

  // Opening Echo again while it runs, from Spotlight, Finder or the Dock, brings the main window forward, as Open Echo
  // in the panel does. Echo answers it itself: the panel put away is always on screen, unseen.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    presentMain()
    return false
  }

  // Right-clicking the Dock icon while controlling gives control back from there.
  func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
    let visit = container?.echo.viewer?.visit
    return DockMenu.make(visit?.menu) {
      visit?.send(.watch)
    }
  }

  // Check for Updates: in the main window's card; a build that names no update feed opens the page Echo is downloaded
  // from instead.
  private func checkForUpdates() {
    guard let container else {
      return
    }
    guard container.configuration.updateSource != nil else {
      Self.open(container.configuration.releases)
      return
    }
    presentMain()
    container.updates.check()
  }

  // Opens a page of Echo's on the web.
  private static func open(_ page: URL?) {
    if let page {
      NSWorkspace.shared.open(page)
    }
  }

  // The main window is made the first time it is wanted, not at every launch, and only the one a launch opens with has
  // the splash.
  private func presentMain(splash: Bool = false) {
    guard let mainController, let container else {
      return
    }
    let window = main ?? makeWindow(mainController, container, splash: splash)
    main = window
    // ⌘N brings the window forward from the panel too, where no click closes it.
    menuBar?.close()
    window.present()
    // Not as a visit brings the window forward, when a card nobody asked for would sit over the other Mac's picture,
    // nor over the introduction, as whose end the controller checks.
    if container.echo.viewer?.visit.visiting == nil, container.preferences.shared.introduction.isOver {
      container.updates.checkWhenOpened()
    }
  }

  // The main window, with its own sheet for a code, which never shows while Settings' does.
  private func makeWindow(_ controller: MainController, _ container: AppContainer, splash: Bool) -> MainWindow {
    let window = MainWindow(
      controller: controller,
      pane: container.pane,
      updates: container.updates,
      splash: splash,
      refreshes: .live,
      reduceMotion: { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    )
    controller.introduction.makePairCode(
      on: .over(window),
      sharing: .live(container.echo, presence: container.presence),
      hidden: container.hidden
    )
    showOneCode(settings?.made?.pairCode)
    return window
  }

  // Keeps the main window's sheet for a code and Settings' from being up at once: asked as each window is made, as
  // either may be made first, and does nothing until both are.
  private func showOneCode(_ settings: PairCodeController?) {
    if let settings {
      mainController?.introduction.pairCode?.takesTurns(with: settings)
    }
  }

  // What opens as Echo starts: a guide cut short by Quit & Reopen picks up where the person was, with the window it
  // came from, an older mark being dropped; else the main window, unless macOS opened Echo at login, when only the menu
  // bar item shows. macOS's Quit & Reopen says nothing of itself to the copy it opens, so the guide's mark tells the
  // introduction it is back as Echo's own Reopen does.
  private func open(_ container: AppContainer, atLogin: Bool) {
    let preferences = container.preferences
    let mark = preferences.guideMark
    let resumes = mark?.resumes(now: .now) == true
    if mark != nil, !resumes {
      preferences.guideMark = nil
    }
    let launch = Launch.opening(
      atLogin: atLogin,
      resumesGuide: resumes,
      reopened: container.configuration.isReopened
    )
    if resumes || container.configuration.isReopened {
      mainController?.introduction.cameBack()
    }
    switch launch {
    case .guide:
      if let mark {
        // Unstructured: Settings says whether Echo opens at login, so the guide and its window wait for macOS's first
        // answer to that, asked a moment ago; runs to its end on its own.
        Task {
          await handler?.loginItem.asking?.value
          show(mark.origin)
          guide?.now.resume(mark)
        }
      }
    case .window(let splash):
      presentMain(splash: splash)
    case .menuBarOnly:
      break
    }
  }

  // Brings back the window the permission guide was opened from: Settings on the page it was left on, or on Permissions
  // once Echo reopened, or the main window, with the introduction's page if that shows.
  private func show(_ origin: GuideMark.Origin) {
    switch origin {
    case .settings:
      // Read before Settings is asked for, as asking makes it.
      let reopened = settings?.made == nil
      settings?.now.show(section: reopened ? .permissions : nil)
    case .introduction, .main: presentMain()
    }
  }
}
