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
  private var setup: Later<SetupController>?
  private var note: GuardNoteController?
  private var posted: PostedInputGuard?
  private var handler: SettingsHandler?
  private var guide: Later<GuideController>?
  private var mainController: MainController?
  private var main: MainWindow?
  private var palette: PaletteController?

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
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
    let (handler, settings, setup) = makeSettings(container)
    let controller = makeMain(container, handler: handler, settings: settings, setup: setup)
    guardInput(container, handler: handler)
    open(container.preferences, atLogin: atLogin)
    // Unstructured: first the menu bar item, once the window's first picture has gone to the screen: made before the
    // window, it held that back for 78 to 85 ms. A copy an update opened then says it is ready and takes over once the
    // copy before it has gone, or quits; tidying what earlier updates left then runs to its end on its own, off the
    // main thread.
    Task {
      menuBar = MenuBarController(
        echo: container.echo,
        router: router(container, handler: handler, settings: settings, setup: setup) { controller.open($0) }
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
          NSApplication.shared.terminate(nil)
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

  // The permission guide, Settings and Setup, over what they share, each made the first time something needs it: made
  // at every launch, Settings' window alone held the main thread for 155 ms.
  private func makeSettings(
    _ container: AppContainer
  ) -> (SettingsHandler, Later<SettingsController>, Later<SetupController>) {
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
      shortcut: ShortcutRecorder(preferences: container.preferences) { KeyCapture.macOSShortcuts() }
    )
    self.handler = handler
    let settings = Later {
      SettingsController(handler: handler, hidden: container.hidden, presence: container.presence)
    }
    self.settings = settings
    let setup = Later { [weak self] in
      SetupController(handler: handler) {
        settings.now.showPairCode()
      } finished: {
        self?.presentMain()
      }
    }
    self.setup = setup
    return (handler, settings, setup)
  }

  // The main window's controller and the main menu, which reads and drives it.
  private func makeMain(
    _ container: AppContainer,
    handler: SettingsHandler,
    settings: Later<SettingsController>,
    setup: Later<SetupController>
  ) -> MainController {
    let echo = container.echo
    let controller = MainController(
      echo: echo,
      preferences: container.preferences,
      permissions: container.permissions,
      pane: container.pane,
      router: router(container, handler: handler, settings: settings, setup: setup) { echo.open($0) }
    ) { [weak self] in
      self?.main?.toggleFullScreen(nil)
    }
    mainController = controller
    var actions = MainMenuActions(
      main: controller,
      settings: settings,
      mainIsKey: { [weak self] in self?.main?.isKeyWindow == true },
      checkUpdates: checkUpdates,
      showWindow: { [weak self] in self?.presentMain() }
    )
    let palette = PaletteController(
      echo: echo,
      preferences: container.preferences,
      actions: actions,
      showDisplay: { controller.send(.viewer(.showDisplay($0))) },
      host: { [weak self] in self?.main },
      holdInput: { [pane = container.pane] in pane.input.held = $0 }
    )
    self.palette = palette
    actions.palette = palette.toggle
    actions.paletteApplies = { palette.applies }
    actions.paletteChord = { palette.chord }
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
    setup: Later<SetupController>,
    open: @escaping (String) -> Void
  ) -> PanelRouter {
    PanelRouter(
      echo: container.echo,
      checkUpdates: checkUpdates,
      open: open,
      openSettings: { settings.now.show(section: $0) },
      openSetup: { setup.now.show() },
      openEcho: { [weak self] in self?.openEcho() },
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
    // Armed again as each session starts, which makes a tap missing before. A viewer allowed to control this Mac counts
    // as controlling it even while Accessibility is off for Echo here: its input goes again before that is told here.
    follow { [echo = container.echo] in
      echo.host.viewerMayControl ? echo.host.viewerKey : nil
    } apply: { key in
      posted.arm()
      person.viewed(by: key)
    }
  }

  // Opening Echo again while it runs, from Spotlight, Finder or the Dock, brings the main window forward, or Setup
  // while it isn't done. Echo answers it itself: the panel put away is always on screen, unseen.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    openEcho()
    return false
  }

  // Open Echo in the panel does what opening Echo again does.
  private func openEcho() {
    guard let container else {
      return
    }
    if container.preferences.setupDone {
      presentMain()
    } else {
      setup?.now.show()
    }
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
      if let releases = container.configuration.releases {
        NSWorkspace.shared.open(releases)
      }
      return
    }
    presentMain()
    container.updates.check()
  }

  // The main window is made the first time it is wanted, not at every launch.
  private func presentMain() {
    guard let mainController, let container else {
      return
    }
    let window =
      main
      ?? MainWindow(
        controller: mainController,
        pane: container.pane,
        updates: container.updates,
        refreshes: .live,
        reduceMotion: { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
      )
    main = window
    window.present()
    // Not as a visit brings the window forward: a card nobody asked for would sit over the other Mac's picture.
    if container.echo.viewer?.visit.visiting == nil {
      container.updates.checkWhenOpened()
    }
  }

  // What opens as Echo starts: a guide cut short by Quit & Reopen picks up where the person was, with the window it
  // came from, an older mark being dropped; else Setup until it is done; else the main window, unless macOS opened
  // Echo at login, when only the menu bar item shows.
  private func open(_ preferences: Preferences, atLogin: Bool) {
    let mark = preferences.guideMark
    let resumes = mark?.resumes(now: .now) == true
    if mark != nil, !resumes {
      preferences.guideMark = nil
    }
    let launch = Launch.opening(atLogin: atLogin, setupDone: preferences.setupDone, resumesGuide: resumes)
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
    case .setup:
      setup?.now.show()
    case .window:
      presentMain()
    case .menuBarOnly:
      break
    }
  }

  // Brings back the window the permission guide was opened from: Setup, even when finished, Settings on Sharing, or the
  // main window.
  private func show(_ origin: GuideMark.Origin) {
    switch origin {
    case .setup: setup?.now.show()
    case .settings: settings?.now.show(section: .sharing)
    case .main: presentMain()
    }
  }
}
