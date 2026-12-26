import AppKit
import EchoFront
import EchoUI
import Observation

/// The main window's own state and what the person does in it: the row chosen, how the sidebar stands, and the
/// window's size and full screen. What the window draws is the app's state, the visit's and this, through
/// ``MainPresenter``.
@Observable
final class MainController {
  /// The window's own state, changed only by the controller and its extensions.
  var session: MainSession {
    didSet { coverPicture() }
  }
  /// Whether the window is key.
  var isKey = false
  /// Whether the introduction's last page started a look since it came, or since Echo came back in front.
  var lookedHere = false
  /// What the window's own code sheet keeps while it is up, and the time left to answer on it, as ``pairCode``, which
  /// nothing can follow, last said.
  var code: PairCodeSession?
  var codeLeft = Duration.zero

  /// The app's state, which the window's own extensions read too.
  @ObservationIgnored let echo: EchoController
  @ObservationIgnored let preferences: Preferences
  @ObservationIgnored let permissions: PermissionWatch
  @ObservationIgnored let configuration: Configuration
  @ObservationIgnored let presence: Presence
  @ObservationIgnored let clock: AppClock
  /// The picture a visit shows on the card, which the window's own changes reach directly.
  @ObservationIgnored let pane: PicturePane
  @ObservationIgnored private let router: PanelRouter
  /// Does what a row of Settings does where the introduction shows it.
  @ObservationIgnored let settings: (SettingsEvent) -> Void
  /// Checks for a newer Echo, as the window opening does.
  @ObservationIgnored let checkUpdates: () -> Void
  /// Enters or leaves full screen, which is the window's own.
  @ObservationIgnored let toggleFullScreen: () -> Void
  // The visit as last seen, as the sidebar and the control hint saw it, and the following that sees it change.
  @ObservationIgnored private var lastSeen: VisitShown?
  @ObservationIgnored private var hintMoment: HintMoment?
  /// What macOS proposed for the screen's edges as the window went into full screen (``ScreenEdges``), kept out of
  /// the window's state, as nothing draws from it.
  @ObservationIgnored var proposedScreenOptions: NSApplication.PresentationOptions = []
  /// The Mac a click chose in the sidebar over the card, by its row, until the next click (``clicked(count:)``).
  @ObservationIgnored var clickedOverCard: String?
  @ObservationIgnored private var visitFollowing: Following?
  @ObservationIgnored private var destinationFollowing: Following?
  /// The sheet that pairs an iPhone or iPad from the introduction, made with the window it shows over.
  @ObservationIgnored var pairCode: PairCodeController?
  /// What following the introduction keeps.
  @ObservationIgnored var introduction = IntroductionWatch()
  /// Whether the window is open, from its coming on screen until it closes.
  @ObservationIgnored var isOpen = false

  /// Creates the controller, with the sidebar as the person last left it.
  ///
  /// - Parameters:
  ///   - echo: The app's state.
  ///   - preferences: What the person chose.
  ///   - permissions: Whether each permission is on, watched while the window is open.
  ///   - configuration: This copy of Echo and the Mac it runs on, whose macOS names the permissions, and which the
  ///     introduction's words depend on.
  ///   - presence: Whether the person is at this Mac.
  ///   - clock: The clock the introduction's looks wait on.
  ///   - pane: The picture a visit shows on the card.
  ///   - router: What the panel's buttons do, in the sidebar under this Mac, and what opens Settings.
  ///   - settings: Does what a row of Settings does where the introduction shows it, as Allow….
  ///   - checkUpdates: Checks for a newer Echo as the introduction ends, as the window opening did not.
  ///   - toggleFullScreen: Enters or leaves full screen, which is the window's own.
  init(
    echo: EchoController,
    preferences: Preferences,
    permissions: PermissionWatch,
    configuration: Configuration,
    presence: Presence,
    clock: AppClock,
    pane: PicturePane,
    router: PanelRouter,
    settings: @escaping (SettingsEvent) -> Void,
    checkUpdates: @escaping () -> Void,
    toggleFullScreen: @escaping () -> Void
  ) {
    self.echo = echo
    self.preferences = preferences
    self.permissions = permissions
    self.configuration = configuration
    self.presence = presence
    self.clock = clock
    self.pane = pane
    self.router = router
    self.settings = settings
    self.checkUpdates = checkUpdates
    self.toggleFullScreen = toggleFullScreen
    session = MainSession(sidebar: SidebarFit(hidden: preferences.sidebarHidden))
    visitFollowing = follow { [echo] in
      echo.viewer?.visit.shown
    } apply: { [weak self] in
      self?.visitChanged($0)
    }
    // A Mac picked to switch to that is listed no more, forgotten or lost to a look, puts its question away, so the
    // picture it covered is uncovered and nothing waits on a question that can't show.
    destinationFollowing = follow { [weak self] in
      self?.destinationListed ?? true
    } apply: { [weak self] listed in
      if !listed {
        self?.session.switching = nil
      }
    }
    pane.input.echoIsOver = { [weak self] in
      self.map { $0.session.isOverPicture(onStage: $0.onStage) } ?? false
    }
    followIntroduction()
  }

  /// What the window draws.
  var state: MainState {
    // While a name or icon is being changed, everything here shows the draft.
    let looks = session.editing?.shown(over: echo.looks) ?? echo.looks
    // One listing for the whole draw: the panel's rows, the Macs and their pages all come from it.
    let listed = echo.directory.listed
    let facts = MainFacts(
      panel: echo.panel(looks: looks, macs: listed, permissions: permissions.states, macOS: configuration.macOS),
      macs: listed,
      macsKnown: echo.macsKnown,
      pages: PageFacts(here: .mac, directory: echo.directory, listed: listed, lastOpened: preferences.lastOpened),
      name: looks.thisDevice.shownName(own: echo.ownName),
      icon: looks.thisDevice.shownIcon(own: echo.ownName),
      looks: looks,
      canLook: echo.canLook,
      looking: echo.isLooking,
      localNetworkOff: echo.search.localNetworkOff,
      permissions: permissions.states,
      asked: preferences.asked,
      reopening: echo.isClosed,
      pictureBlocked: echo.host.pictureBlocked,
      opening: echo.viewer?.visit.connection.opening,
      visiting: echo.viewer?.visit.visiting,
      visit: visit,
      introduction: introductionFacts,
      offersFinishing: preferences.shared.introduction.offersFinishing
    )
    return MainPresenter.state(facts, session: session)
  }

  // Whether a Mac picked to switch to, if one is, is still listed.
  private var destinationListed: Bool {
    session.switching.map { $0.destination(in: echo.directory.listed) != nil } ?? true
  }

  /// Whether the window asks before leaving the Mac open for the row picked.
  var prompting: Bool {
    session.switching?.prompting(over: visit, in: echo.directory.listed) != nil
  }

  /// The visit open, as it shows, if any.
  var visit: VisitShown? {
    echo.viewer?.visit.shown
  }

  /// Whether a visit's picture has the card.
  var onStage: Bool {
    visit?.onStage == true
  }

  /// Whether a Mac is being opened that hasn't let this one in, which Cancel in the header, and Esc, call off; not
  /// while a page of the introduction shows, which has both, and says which presses count.
  var connecting: Bool {
    !preferences.isIntroducing && visit.map { !$0.letIn && !$0.ended } ?? false
  }

  /// Whether the sidebar shows over the card now, which Esc puts away.
  var overlayShown: Bool {
    session.sidebar.overlayShown(onStage: onStage)
  }

  /// Handles what the person does in the window.
  ///
  /// - Parameter event: What they did.
  func send(_ event: MainWindowEvent) {
    switch event {
    case .main(let event):
      send(event)
    case .panel(let event):
      keepLook()
      router.handle(event)
    case .showCode:
      keepLook()
      if !echo.sharing {
        router.handle(.share(true))
      }
      router.handle(.pairCode)
    case .press(let row):
      if let press = state.press(row: row) {
        send(press)
      }
    case .step(let item):
      keepLook()
      choose(item, keepingSidebar: true)
    }
  }

  /// Handles what the person does in the views the window shares with iOS's.
  ///
  /// - Parameter event: What they did.
  func send(_ event: MainEvent) {
    // Anything else done in the window, as a click on another row or a new edit, keeps the name being changed, as a
    // click away from the editor does.
    if !event.changesLook {
      keepLook()
    }
    switch event {
    case .select(let item):
      if overlayShown, case .mac(let row) = item {
        clickedOverCard = row
      }
      choose(item)
    case .toggleSidebar:
      toggleSidebar()
    case .dismissSidebarOverlay:
      session.sidebar = session.sidebar.dismissed()
    case .open(let id):
      open(id)
    case .lookAgain:
      echo.lookForMacs(asked: true)
    case .viewer(let event):
      handle(event, from: .window)
    case .toggleFullScreen:
      toggleFullScreen()
    case .stay:
      session.switching = nil
    case .confirmSwitch:
      confirmSwitch()
    case .edit(let target, let place):
      edit(target, at: place)
    case .editor(let event):
      changeLook(event)
    case .forget(.forgetOpened(let id)):
      forgetOpened(id)
    case .introduction(let event):
      introduce(event)
    case .forget:
      break
    }
  }

  /// Opens a Mac on the card, choosing it: from its page, or from the menu of its row or the panel, where a Mac open
  /// here gives way at once, as they said Switch. The Mac open gives way before the window's own state changes, in one
  /// step, so nothing over its picture is ever put away while it is still open.
  ///
  /// - Parameter id: The Mac's row, by its address.
  func open(_ id: String) {
    echo.open(id)
    var next = session
    next.chosen = choice(ofRow: id) ?? next.chosen
    next.sidebar = next.sidebar.dismissed()
    next.switching = nil
    session = next
  }

  // A row picked while a visit is open does what ``SwitchChoice`` says. The window's state changes in one step, so the
  // sidebar over the picture goes as the question comes, and the picture is never uncovered in between.
  private func choose(_ item: SidebarItem, keepingSidebar: Bool = false) {
    let mac = echo.directory.listed.first { item == .mac($0.id) }
    guard let picked = mac.map({ Chosen.mac(choiceID: $0.choiceID) }) ?? (item == .add ? .add : nil) else {
      return
    }
    var next = session
    next.stepped = keepingSidebar
    if !keepingSidebar {
      next.sidebar = next.sidebar.dismissed()
    }
    switch SwitchChoice.of(isVisited: mac.map { visit?.visits($0) == true } ?? false, visit: visit) {
    case .stay:
      break
    case .ask:
      echo.viewer?.visit.opensToWatch()
      if let visit {
        next.switching = SwitchAsk(picked: picked, visit: visit.serial)
      }
    case .leaveAndChoose:
      echo.viewer?.visit.disconnect()
      next.chosen = picked
    case .choose:
      echo.viewer?.visit.opensToWatch()
      next.chosen = picked
    }
    session = next
  }

  // Starts changing a Mac's look, keeping any other change still open. A name isn't changed in place under the switch
  // prompt, or in a sidebar no longer showing, as when it went while a row's menu was up.
  private func edit(_ target: EditTarget, at place: EditPlace) {
    keepLook()
    guard place != .inPlace || (session.switching == nil && sidebarShown) else {
      return
    }
    let looks = echo.looks
    switch target {
    case .thisMac:
      session.editing = MacEdit(.thisDevice, place: place, own: echo.ownName, look: looks.thisDevice)
    case .mac(let id):
      guard let mac = echo.directory.listed.first(where: { $0.id == id }) else {
        return
      }
      session.editing = .renaming(mac, at: place, looks: looks)
    }
  }

  // Keeps the name being changed as it shows, if one is.
  func keepLook() {
    changeLook(.save)
  }

  private func changeLook(_ event: MacEditorEvent) {
    var editing = session.editing
    let kept = MacEdit.answer(event, to: &editing)
    session.editing = editing
    if let kept {
      echo.send(kept.keeping)
    }
  }

  // Switch opens the Mac picked, and Leave shows the pair page, while the question is still over the visit it was asked
  // during.
  private func confirmSwitch() {
    switch session.switching?.confirming(over: visit, in: echo.directory.listed) {
    case .mac(let mac): open(mac.id)
    case .pair: leaveToPair()
    case nil: session.switching = nil
    }
  }

  // A row's choice, kept by what stays the same wherever a look finds the Mac.
  private func choice(ofRow id: String) -> Chosen? {
    echo.directory.listed.first { $0.id == id }
      .map { .mac(choiceID: $0.choiceID) }
  }

  // As a visit's picture arrives on the card or leaves it, the sidebar shown over the card goes; the choice goes on
  // with the visit to its Mac; a question about switching goes with the visit it was asked over; and the control hint
  // may play again.
  private func visitChanged(_ visit: VisitShown?) {
    let seen = lastSeen
    lastSeen = visit
    let onStage = visit?.onStage == true
    var next = session
    if onStage != (seen?.onStage == true) {
      next.sidebar = next.sidebar.dismissed()
      // What the edit was shown from may go with the sidebar: what it shows is kept.
      next.editing = nil
      keepLook()
    }
    if let visit {
      next.chosen = next.chosen?.following(seen?.choiceID, to: visit.choiceID)
      // A Mac allowed to open this one is visited by its key from the start, but listed at its address until it lets
      // this one in.
      if visit.letIn {
        next.chosen = next.chosen?.following(visit.address, to: visit.choiceID)
      }
    }
    if let ask = next.switching, !ask.stays(with: visit) {
      next.switching = nil
    }
    replayHintIfDue(&next)
    if next != session {
      session = next
    }
  }

  /// Plays the control hint again when ``HintMoment`` says so, from the moment last seen to the one `next` makes.
  ///
  /// - Parameter next: The window's state to come.
  func replayHintIfDue(_ next: inout MainSession) {
    let moment = visit.map { visit in
      HintMoment(
        visit: visit.serial,
        pulse: visit.pulse,
        watching: visit.chrome.chosen == .watching,
        hasScreen: visit.onStage && next.fullScreen.isFullScreen && next.fullScreen.hasLanded
      )
    }
    if let moment, moment.replaysHint(after: hintMoment) {
      next.hintPlays += 1
    }
    hintMoment = moment
  }

  private func coverPicture() {
    echo.viewer?.visit.cover(session.coversPicture(onStage: onStage))
  }
}
