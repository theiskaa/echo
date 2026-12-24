import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Observation
import SwiftUI

/// The window on iOS: the look for the Macs, run each time the scene becomes active with no visit under way, as the
/// person leaves a visit and as they pull the list of Macs down, and stopped as the scene goes to the background; the
/// row the person chose, whether the list or its page is in front, whether the list shows beside the page, the stage's
/// visits, and Settings, with the pages open in it. A paired Mac's row renames it and forgets it from its menu, as its
/// page does; a Forget that fails shows the Mac's page, which says why. The choice is kept in the preferences, so it
/// opens on the last one, and shows nothing chosen until the paired Macs are read; once they are, a scene made again
/// soon after iOS ended Echo opens the Mac it left, as ``SceneRule`` says. Add a Mac or another Mac's page chosen while
/// a visit is under way shows in its place, and the visit goes on behind it until the person shows it again from the
/// home's card, which holds a small still of its picture, made only while ``HomeLive`` wants one; only another Mac's
/// Open lets it go, disconnecting it as that Mac opens. One column wide, leaving a visit lands where ``LeaveLanding``
/// says, and with no Mac paired the page for adding one is in front once the paired list is read. The list of Macs, a
/// page chosen over a visit's picture, or Settings over it covers it, so nothing goes to the Mac meanwhile, and the
/// keys row hides (``KeyRowShown``); so does Help › Gestures. A tap on the picture under the list puts the list away.
/// The card of the bar's saving mark opens over the picture, which goes on showing under it, and closes by itself
/// once the device saves nothing; while it is open nothing goes to the Mac either, no key among it, and the keys row
/// stays in its place, dimmed. Adding a Mac opens the sheet for adding one (``ScanController``), and a code it takes
/// opens its Mac carrying the code, where the person scanned. Nothing of a code is logged. While a new person is on the
/// introduction, its page is all the window shows, and Echo looks only as its last page says
/// (``MobileController/followIntroduction()``).
@Observable
final class MobileController {
  /// The longest a pull's spinner waits for its look. A look hears this network for 1.5 s and gives each Mac it asks
  /// 2 s, four at a time, so a dozen silent Macs take under 8 s; only a launch's first look, held by the system's
  /// alert, or a crowd of Macs takes longer.
  static let pullLasts = Duration.seconds(8)

  // Kept by what stays the same wherever a look finds the Mac, in the preferences.
  private var chosen: Chosen? {
    get { preferences.choice.chosen }
    set { preferences.choice.chosen = newValue }
  }
  // Which is in front while the window is one column wide: the list until the person chooses a row, opens or pairs,
  // and again once they go back. Kept with the row. Back to the list leaves the visit's picture: its sound is muted
  // then and there, and only a press on its speaker brings it back.
  private var front: MobileFront {
    get { preferences.choice.front }
    set {
      preferences.choice.front = newValue
      if newValue == .list {
        visit?.muteSound()
      } else {
        leaving = nil
      }
    }
  }
  // What the system's sidebar button, or the system as it lays the two out, last made of the list and the page while
  // the window has room for both.
  private var columns = MobileColumnsChoice()
  // Whether the paired Macs have been read since the window opened, so the rows and the choice are known.
  private(set) var pairedRead = false
  // Whether the Mac a scene made again left is still to open, as the scene went away while the paired Macs were read:
  // it opens as the scene is active again.
  @ObservationIgnored private var leftWaits = false
  // Whether Settings is open, the pages open in it, and a name and icon while they are changed.
  private(set) var settings = MobileSettingsSession()
  // Why the last Forget failed and for which Mac, by its choice id, which the Mac's page says until another page is
  // chosen, a Mac is opened or Forget is asked again.
  private var forgetFailed: (id: String, why: String)?
  private(set) var gesturesOpen = false
  /// The command palette: whether it is open, what is typed in it, and the row run while it leaves.
  var palette = PaletteSession()
  // Whether a hardware keyboard is attached as GameController or Echo's own keyboard last told, for a window with no
  // stage.
  private var keyboardAttached = false
  /// The system's picker a palette row opened, while it is up, with the visit and the control it was opened under.
  var pickRequest: PickRequest?
  // Whether the card of the bar's saving mark is open: the person opened it from the mark, and neither they nor the
  // mark's going has shut it.
  private var savingOpen = false
  // A Mac's Tailscale name or address as typed on the page for adding a Mac.
  private var typed = ""
  // The opening of the visit the person last stepped aside from to another page (``VisitShown/opening``), which shows
  // in its place while the choice is not its row.
  private var aside: Int?
  // Whether the home's card of the Mac open here is in sight, as the view last said.
  private var cardInSight = false
  // Whether the page is in sight, and whether the window is one column wide, as the view last said.
  private var pageInSight = false
  private var oneColumn = true
  // The window as it was before its page was left, which the page goes on showing until it slid away, the picture on it
  // too.
  private var leaving: MobileMainState? {
    didSet {
      stage?.pane.slidesAway = leaving != nil
    }
  }

  /// The stage's visits, while this device's key could be read.
  let stage: StageController?
  /// The sheet for adding a Mac and its camera.
  let scan: ScanController
  /// Settings' recorder for the control shortcut.
  let recorder: MobileShortcutRecorder
  @ObservationIgnored private let device: Result<ThisDevice, LinkError>
  @ObservationIgnored let kind: DeviceKind
  @ObservationIgnored let search: MacSearch
  @ObservationIgnored let preferences: MobilePreferences
  // Whether the device plays haptics, as its hardware told as the app was put together.
  @ObservationIgnored private let playsHaptics: Bool
  // What the person feels of the window: a code read.
  @ObservationIgnored private let haptics: Haptics
  // Opens Echo's page in the system's Settings.
  @ObservationIgnored let openSettings: @MainActor @Sendable () -> Void
  // The app's version and build, which Settings shows at its foot.
  @ObservationIgnored private let version: (number: String, build: String)
  // Follows keyboards being attached and going, for as long as the window lives.
  @ObservationIgnored private var keyboards: Task<Void, Never>?
  // What the window follows of itself, its stage and its visit, which stops as it goes.
  @ObservationIgnored private var followings: [Following] = []
  // Whether the scene is active, as a look that nobody asked for starts only then, and a still of the visit's
  // picture is made for the home's card only then.
  private(set) var isActive = false
  // Whether the scene is in the background, where the typing row hides what is typed before the system's snapshot.
  private var inBackground = false
  // What the visit knew its Mac by when it was opened or last changed: while the choice is still that Mac, it is the
  // visit's.
  @ObservationIgnored private var visited: String?
  @ObservationIgnored let clock: any Clock<Duration>
  // The date and time now, which when a Mac was last opened and when a visit was left are read against.
  @ObservationIgnored private let now: @MainActor @Sendable () -> Date
  #if DEBUG
    // An ask from outside the window to show a Mac, kept until it is settled: the time since it came, and when in that
    // time the paired Macs were read, where it came before they were.
    @ObservationIgnored var glanceKept: (ask: GlanceAsk, since: @Sendable () -> Duration, listRead: Duration?)?
  #endif
  // Where the visit was opened, and whether its Mac has let this device in since: where leaving it lands.
  @ObservationIgnored private var began = LeaveLanding.home
  @ObservationIgnored private(set) var letIn = false
  /// Whether the introduction has looked since its last page came, or since Echo came back in front.
  var lookedHere = false
  /// Whether the splash is over the window, as the window's root says.
  var isUnderSplash = false
  /// The wait before the introduction's next look, and how long it is; nil with none.
  @ObservationIgnored var lookWait: (length: Duration, task: Task<Void, Never>)?

  /// Creates the controller; nothing is looked for until the scene becomes active.
  ///
  /// - Parameters:
  ///   - device: This device's key and paired Macs, or why they couldn't be read.
  ///   - kind: The kind of device it is.
  ///   - search: The look for the Macs.
  ///   - preferences: The person's choices.
  ///   - seams: What the stage asks of the world outside: the system, the clipboard, the clock, the device's uptime,
  ///     the date and time now and how each visit's link is reached; whether the device plays haptics; how Echo's page
  ///     in the system's Settings opens; the camera that scans a Mac's code; and the app's version.
  init(
    device: Result<ThisDevice, LinkError>,
    kind: DeviceKind,
    search: MacSearch,
    preferences: MobilePreferences,
    seams: MobileSeams
  ) {
    self.device = device
    self.kind = kind
    self.search = search
    self.preferences = preferences
    playsHaptics = seams.playsHaptics
    openSettings = seams.openSettings
    version = seams.version
    clock = seams.clock
    now = seams.now
    haptics = Haptics(now: seams.clock.elapsed(), player: seams.haptics) { [playsHaptics = seams.playsHaptics] in
      playsHaptics && preferences.haptics
    }
    scan = ScanController(seams: seams, haptics: haptics)
    recorder = MobileShortcutRecorder(preferences: preferences)
    guard case .success(let thisDevice) = device else {
      stage = nil
      // There is no key to pair with, so nothing to set up.
      preferences.introduction.setAside()
      scan.accepted = { [weak self] in self?.open($0, of: $1) }
      return
    }
    // The stage is made before this controller is whole, so what it calls finds the controller once it is.
    weak var owner: MobileController?
    stage = StageController(
      device: thisDevice,
      kind: kind,
      preferences: preferences,
      seams: seams,
      uncover: { owner?.uncover() },
      onChange: { [store = thisDevice.store] in
        let owner = owner
        // Taken now: a visit that ends during the read is gone from the stage after it.
        let visit = owner?.visit
        if let visit {
          owner?.search.ended(visit)
        }
        // Unstructured: one short read of the paired list, as a visit pairs, ends or forgets a key, after which the
        // choice follows the visit to its Mac's row.
        Task {
          let paired = await store.macs
          owner?.read(paired: paired, visit: visit)
          owner?.chooseVisited()
        }
      },
      heardTailnet: { owner?.lookAgain() }
    )
    owner = self
    scan.accepted = { owner?.open($0, of: $1) }
    // ⌃⌘K caught on the stage while controlling, as the control shortcut is.
    stage?.pane.events.palette = { owner?.openPalette() }
    let covered = follow { [weak self] in
      self?.inputCovered ?? false
    } apply: { [weak self] in
      self?.visit?.cover($0)
    }
    let row = follow { [weak self] in
      self?.rowShows ?? false
    } apply: { [weak self] in
      self?.stage?.row(shows: $0)
    }
    // The strip's note is read as it shows, once, as nothing else would draw VoiceOver to it.
    var said: String?
    let stripNote = follow { [weak self] in
      self?.strip?.announced
    } apply: { note in
      if let note, note != said {
        AccessibilityNotification.Announcement(note)
          .post()
      }
      said = note
    }
    // The files card's end, or what waits for the person on it, is read once for each transfer or offer, as the
    // person can see it (``CardAnnouncing``).
    let announcement = follow { [weak self] in
      self?.visit?.announcement
    } apply: { said in
      if let said {
        AccessibilityNotification.Announcement(said.words)
          .post()
      }
    }
    // What the scan sheet says of a read is read as it shows, as nothing else would draw VoiceOver to it.
    let scanNote = follow { [weak self] in
      MobilePresenter.scanNote(self?.scan.facts.refused)
    } apply: { note in
      if let note {
        AccessibilityNotification.Announcement(note)
          .post()
      }
    }
    // Once the device saves nothing, the mark goes and its card with it, which then stays shut until asked for again.
    let savingGone = follow { [weak self] in
      self?.visit?.shown?.chrome.saving == nil
    } apply: { [weak self] gone in
      if gone {
        self?.savingOpen = false
      }
    }
    let wasLetIn = follow { [weak self] in
      self?.visit?.shown?.letIn == true
    } apply: { [weak self] letIn in
      guard let self, letIn else {
        return
      }
      self.letIn = true
      // The Mac typed is added, so the field is empty for the next one.
      if let dialled = visit?.shown?.address, TypedAddress.names(typed, dialled: dialled) {
        typed = ""
      }
    }
    // The scan sheet, while it waits on the Mac just scanned, follows that Mac's visit, and comes down as the visit
    // is let in, ends or goes.
    let scanVisit = follow { [weak self] in
      self?.visit?.shown.map { ScanVisit(scanned: $0.scanned, letIn: $0.letIn, ended: $0.ended) }
    } apply: { [weak self] visit in
      self?.scan.wait(on: visit)
    }
    // The card's still of the visit's picture is made, kept or let go as the home's rule says.
    let still = follow { [weak self] in
      self?.live.still ?? .gone
    } apply: { [weak self] in
      self?.stage?.pane.still.want($0)
    }
    // A picture alone in a window with room for the list too is the page in front, though the person went back from it
    // while the window was one column wide: it takes input, and stays in sight as the window narrows again.
    let widened = follow { [weak self] in
      self.map { $0.front == .list && $0.pictureAlone } ?? false
    } apply: { [weak self] behind in
      if behind {
        self?.front = .page
      }
    }
    // Once a look hears the Mac a visit found nobody at, the look says where it stands, and the visit closes.
    let heardAgain = follow { [weak self] in
      self?.macHeardAgain
    } apply: { [weak self] mac in
      if let mac {
        self?.closeUnanswered(at: mac)
      }
    }
    // The row lit in Actions stays the one Return runs while it can. Set only as it changes: setting it draws again.
    let lit = follow { [weak self] in
      self?.shownPalette?.chosen
    } apply: { [weak self] lit in
      if let self, lit != palette.chosen {
        palette.drew(lit: lit)
      }
    }
    followings =
      [
        covered, row, stripNote, announcement, scanNote, savingGone, wasLetIn, scanVisit, still, widened,
        heardAgain, lit,
      ] + followIntroduction()
    keyboardAttached = seams.hardwareKeyboard()
    let changes = seams.hardwareKeyboardChanges()
    // Unstructured: follows keyboards being attached and going for as long as the window lives; cancelled as it goes.
    keyboards = Task { [weak self] in
      for await attached in changes {
        self?.keyboard(attached: attached)
      }
    }
  }

  isolated deinit {
    keyboards?.cancel()
    lookWait?.task.cancel()
    for following in followings {
      following.stop()
    }
  }

  /// A hardware keyboard was attached, or the last one went, as GameController or Echo's own keyboard tells
  /// (``KeyboardShown``), which the stage's input follows (``StageInput/hardwareKeyboard``). Only a change counts: told
  /// a keyboard is attached while one already was, the row stays as the person last had it.
  ///
  /// - Parameter attached: Whether a hardware keyboard is attached now.
  func keyboard(attached: Bool) {
    keyboardAttached = attached
    stage?.pane.input.hardwareKeyboard = attached
  }

  /// Whether a hardware keyboard is attached, with a visit or without one: as the stage's input knows it, which a key
  /// from one also tells where GameController missed it, so the palette and the stage never disagree.
  var hardwareKeyboard: Bool {
    stage?.pane.input.hardwareKeyboard ?? keyboardAttached
  }

  /// Echo's keyboard comes, goes or changes height over `duration` seconds, as it tells: the zoom to type rides it.
  ///
  /// - Parameter duration: How long it takes, in seconds.
  func keyboard(moves duration: Double) {
    stage?.pane.keyboard(moves: duration)
  }

  /// Echo's keyboard floats over the window there, or no longer does: the caret is kept clear of it.
  ///
  /// - Parameter frame: Where, in the window's coordinates; nil while it is docked or down.
  func keyboard(floatsOver frame: CGRect?) {
    stage?.pane.keyboard(floatsOver: frame)
  }

  /// What the window draws.
  var state: MobileMainState {
    let current = current
    return leaving.map { current.slidingAway(as: $0) } ?? current
  }

  // The window as everything stands now.
  private var current: MobileMainState {
    let paired = search.directory.paired
    // The Macs are listed once for the whole draw, which everything below that needs them reads.
    let listed = search.directory.listed
    let covered = pictureCovered(in: listed)
    let looks = preferences.looks(showing: settings.editing)
    var pages = PageFacts(
      here: kind.here,
      directory: search.directory,
      listed: listed,
      lastOpened: preferences.lastOpened
    )
    pages.now = now()
    return MobilePresenter.state(
      directory: DirectoryFacts(
        macs: listed,
        paired: paired,
        pages: pages,
        looks: looks,
        looking: search.isLooking,
        localNetworkOff: search.localNetworkOff,
        hasTunnel: search.hasTunnel,
        hasKey: stage != nil,
        pairedRead: pairedRead
      ),
      selection: SelectionFacts(
        chosen: chosen,
        aside: aside,
        editing: settings.editing,
        forgetFailed: forgetFailed,
        typed: typed,
        scan: scan.facts,
        front: front,
        columns: columns
      ),
      visit: visit?.shown,
      picture: stage?.pane.pictureFacts ?? PictureFacts(),
      overlays: OverlayFacts(
        settings: settings.isOpen
          ? MobileSettingsPresenter.state(
            ownName: kind.defaultName,
            look: looks.thisDevice,
            editing: settings.editing,
            keys: keysChoice,
            pointing: preferences.pointingDefault,
            tracking: preferences.trackingSpeed,
            leftHanded: preferences.padPlaces.leftHanded,
            dragLock: preferences.dragLock,
            saveEnergy: preferences.saveEnergy,
            sentFiles: preferences.sentFiles,
            path: settings.path,
            version: version,
            here: kind.here,
            menuBar: kind.menuBar
          ) : nil,
        gestures: gesturesOpen ? gestureList : nil,
        savingOpen: savingOpen,
        keys: keyRow(covered: pictureCovered(in: listed, palette: false)),
        strip: strip(covered: covered),
        windowItems: windowItems(covered: covered),
        palette: paletteState(listed: listed)
      ),
      preferences: PreferenceFacts(
        name: preferences.name,
        ownName: kind.defaultName,
        padPlaces: preferences.padPlaces,
        rowCards: KeyRowCapPresenter.cards(
          preferences.keyRow,
          hardwareKeyboard: stage?.pane.input.hardwareKeyboard ?? false
        ),
        rowWanted: preferences.showKeys.shows(helping: rowHelps),
        picks: preferences.pointing
      ),
      introduction: introductionFacts(listed: listed, looks: looks)
    )
  }

  /// The scene's title: the visited Mac's name while a visit is under way, as its menu is named; nil, for the app's
  /// name, otherwise.
  var sceneTitle: String? {
    menu.mac?.items.name
  }

  /// What the menu bar shows: the View menu's items, and the Mac's menu while a visit is under way.
  var menu: MobileMenuState {
    var menu = menu(covered: pictureCovered)
    menu.open = open
    menu.looksAgain = looksAgain
    // Behind a sheet ⌘= can't answer (``WindowMenu``), so the picture's size stays as it is with its other keys too.
    menu.scaleOn = menu.scaleOn && isClear
    menu.opensPalette = menu.settingsOn && isClear && !palette.isOpen
    return menu
  }

  // What Open in File does on the page in front: nothing while a visit is under way or something is over the window.
  // The page is the window's own as it draws, so ``menu(covered:)``, which that draw reads, never asks for it.
  private var open: MainEvent? {
    guard visit?.shown?.ended != false, !oneColumn || front == .page, isClear, !palette.isOpen else {
      return nil
    }
    return current.stage.open
  }

  // Whether Look Again in View applies: none runs yet, and what it finds has a place in sight, as on the list of Macs,
  // a page in the picture's place and the sheet for adding a Mac, also behind Actions, which shows its key.
  private var looksAgain: Bool {
    guard stage != nil, !search.isLooking, !windowCovered else {
      return false
    }
    let aside = steppedAside(in: search.directory.listed)
    return scan.isUp || front == .list || onStage(steppedAside: aside) == nil || listCoversPicture(steppedAside: aside)
  }

  /// Whether nothing of Echo's is over the window's page and its list, Actions aside.
  var isClear: Bool {
    !windowCovered && !scan.isUp
  }

  // Whether something of Echo's is over the window's page and its list, the sheet for adding a Mac and Actions aside:
  // the introduction, Settings, Gestures, a picker, the card of what the device saves, or a Mac's name being changed.
  private var windowCovered: Bool {
    introducing || settings.isOpen || gesturesOpen || picking != nil || savingOpen || settings.editing != nil
  }

  // What the menu bar shows, with the picture covered or not.
  func menu(covered: Bool) -> MobileMenuState {
    MobileMenuPresenter.state(
      viewer: visit?.menu,
      visit: visit?.shown,
      keys: keysChoice,
      keyboard: keyboardItem(covered: covered),
      between: stage?.pane.between ?? false,
      pointing: stage?.pane.input.touchMode,
      covered: covered || savingOpen || picking != nil,
      addsMac: stage != nil && !scan.isUp && picking == nil,
      keysDown: stage?.pane.input.commandKeysDown ?? [],
      introducing: introducing
    )
  }

  /// Whether a visit left a moment ago comes back as the window opens (``SceneRule``), which has no splash over it.
  /// Asked before the scene's first phase, which opens it; the visit is kept as left meanwhile.
  var comesBack: Bool {
    guard stage != nil, let left = preferences.left else {
      return false
    }
    return SceneRule.dials(leftAt: left.at, now: now())
  }

  /// The scene's phase changed: the stage's visit stops drawing, leaves or comes back; a look under way stops as the
  /// scene goes to the background, and one runs as it becomes active unless a visit has the stage. The sheet's camera
  /// runs only while the scene is active, and whether Echo may use the camera is read again as it becomes so, as the
  /// person may have changed it in the system's Settings: the sheet shows the camera, or goes on without it, as it
  /// says.
  ///
  /// - Parameter phase: The phase it is in now.
  func enter(_ phase: ScenePhase) {
    isActive = phase == .active
    inBackground = phase == .background
    scan.scene(active: isActive)
    stage?.enter(phase)
    if phase == .background {
      search.stop()
      // A name in the field has no Save to press, so it is kept before the system may end Echo.
      keepLook(settings.keepDeviceName())
    }
    if isActive {
      #if DEBUG
        settleGlance()
      #endif
      returnToIntroduction()
      lookForMacs(asked: false)
    }
  }

  #if DEBUG
    /// What the ask kept from outside the window comes to now (``GlanceRule``).
    var glanceStep: GlanceStep? {
      glanceKept.map { kept in
        GlanceRule.step(
          for: kept.ask,
          age: kept.since(),
          sceneActive: isActive,
          paired: pairedRead ? search.directory.paired.map(\.choiceID) : nil,
          lastOpened: preferences.lastOpened,
          visiting: visit?.shown.flatMap { $0.ended ? nil : $0.choiceID },
          left: preferences.left,
          now: now()
        )
      }
    }

    /// Does what an ask from outside the window came to. A Mac is opened as its row's Open opens it, whatever the last
    /// look said of it, and leaving its visit lands on the home. Whatever stood over the window gives way, the scan
    /// sheet, Settings and Help › Gestures, and the visit the stage left is kept no longer.
    ///
    /// - Parameters:
    ///   - step: What it came to.
    ///   - first: What came before the dial, on the way to the first picture of a Mac it opens.
    func take(_ step: GlanceStep, counting first: FirstPicture) {
      switch step {
      case .wait, .drop:
        return
      case .show:
        showVisit()
      case .add:
        front = .list
      case .home:
        front = .list
      case .page(let choiceID):
        select(choiceID: choiceID)
      case .open(let choiceID, let scale):
        if let mac = search.directory.listed.first(where: { $0.choiceID == choiceID }), mac.address != nil {
          open(mac, from: .home, at: scale, counting: first)
        } else {
          // A paired Mac whose address another now answers at has no dial: its page says so.
          select(choiceID: choiceID)
        }
      }
      closeSettings()
      scan.close()
      clearWindow()
      _ = stage?.takeLeft(now: now())
      // Adding a Mac is its sheet, which goes up once whatever stood over the window gave way.
      if step == .add {
        addMac()
      }
    }

    // The page of the paired Mac known by `choiceID` comes in front, as its row chosen in the list brings it.
    private func select(choiceID: String) {
      if let mac = search.directory.listed.first(where: { $0.choiceID == choiceID }) {
        select(mac.id)
      }
    }
  #endif

  /// Does what the person asks.
  ///
  /// - Parameter event: What they did.
  func send(_ event: MobileEvent) {
    if ScanSheetRule.givesWay(to: event) {
      scan.close()
      clearWindow()
    }
    switch event {
    case .main(.select(.add)):
      // With the sheet up, a Mac it waits on or a name typed in it stays, and so does a page of the introduction.
      if !scan.isUp, !introducing {
        addMac()
      }
    case .main(.select(.mac(let id))):
      select(id)
    case .main(.open(let id)):
      open(id)
    case .main(.viewer(.scale(let scale))) where stage != nil:
      // Fit or 100% from any zoom: the stage zooms there, and tells the visit as the window's controls name it.
      stage?.pane.ask(scale)
    case .main(.viewer(.scanAgain)):
      send(.main(.viewer(.leave)))
      scan.open()
    case .main(.viewer(.openSystemSettings)):
      openSettings()
    case .main(.viewer(.again)) where typedUnanswered:
      // Tailscale may be on by now, or the Mac heard on this network, so the name typed may lead elsewhere.
      pairTyped()
    case .main(.viewer(let event)):
      if event == .again, visit?.shown?.ended == true {
        columns.visitStartsAgain()
        aside = nil
      }
      if event == .control || event == .toggleControl {
        uncoverToControl()
      }
      // No look starts by itself as the visit is changed, so the Macs still read as they did before it; only a list of
      // a tailnet's Macs heard during it starts one.
      let wasShown = visit?.shown != nil
      slidingAway {
        visit?.send(event)
        if wasShown, visit?.shown == nil {
          land()
          lookForMacs(asked: false)
        }
      }
    case .main(.edit(.mac(let id), let place)) where place != .inPlace:
      editListed(id, at: place)
    case .main(.editor(let change)):
      keepLook(settings.answer(change))
    case .main(.lookAgain):
      lookForMacs(asked: true)
    case .main(.introduction(let event)):
      answer(event)
    case .main:
      break
    case .showVisit:
      showVisit()
    case .cardInSight(let inSight):
      cardInSight = inSight
    case .pageInSight(let inSight):
      pageInSight = inSight
      if !inSight {
        leaving = nil
      }
    case .oneColumn(let one):
      oneColumn = one
      leaving = nil
    case .goBack:
      let inSight = current.bar != nil
      slidingAway {
        if front == .page, visit?.shown?.leavesWithBack(inSight: inSight, in: search.directory.listed) == true {
          send(.main(.viewer(.leave)))
        }
        front = .list
      }
    case .columns(let made):
      keepColumns(made)
    case .openSettings:
      keepLook(settings.open())
    case .closeSettings:
      closeSettings()
    case .settingsPath(let path):
      openPages(path)
    case .deviceName:
      editDevice()
    case .name(let text):
      preferences.name = MacName.typed(text)
    case .settings(.editor(let change)):
      keepLook(settings.answer(change))
    case .settings(.forgetOpened(let id)):
      forget(id)
    case .settings(.recordShortcut):
      recorder.toggle()
    case .settings(.resetShortcut):
      recorder.reset()
    case .settings(.picture(.saveEnergy(let on))):
      preferences.saveEnergy = on
    case .settings:
      break
    case .remaps(let on):
      preferences.remaps = on
    case .showKeys(let place):
      preferences.showKeys = MobileSettingsPresenter.showKeys(place)
    case .haptics(let on):
      preferences.haptics = on
    case .zoomToType(let on):
      preferences.zoomsToType = on
    case .lineTyping(let on):
      preferences.lineTyping = on
    case .periodEscapes(let on):
      preferences.periodEscapes = on
    case .swipeKey(let place):
      preferences.swipeKey = MobileSettingsPresenter.swipeKey(place)
    case .pointing(let place):
      preferences.pointingDefault = MobileSettingsPresenter.pointing(place)
    case .macPointing(let id, let place):
      preferences.pointing[id] = MobileSettingsPresenter.macPointing(place)
    case .trackingSpeed(let step):
      preferences.trackingSpeed = TrackingSpeed(step: step)
    case .leftHanded(let on):
      preferences.padPlaces.leftHanded = on
    case .dragging(let place):
      preferences.dragLock = MobileSettingsPresenter.dragLock(place)
    case .sentFiles(let place):
      preferences.sentFiles = MobileSettingsPresenter.sentFiles(place)
    case .toggleControl:
      uncoverToControl()
      stage?.pane.input.toggleFromMenu()
    case .switchApps:
      stage?.switchApps()
    case .spotlight:
      stage?.spotlight()
    case .macCommand(let command):
      stage?.run(command)
    case .toggleKeys:
      let attached = stage?.pane.input.hardwareKeyboard ?? false
      preferences.showKeys = preferences.showKeys.toggled(helping: rowHelps, hardwareKeyboard: attached)
    case .zoom(let zoomingIn):
      stage?.pane.step(in: zoomingIn)
    case .toggleKeyboard:
      stage?.pane.input.toggleKeyboard()
    case .switchPointing:
      stage?.switchPointing()
    case .takeOnPad:
      stage?.pane.input.takenOnPad()
      send(.main(.viewer(.control)))
    case .skipLesson:
      stage?.pane.input.skipLesson()
    case .openPalette:
      openPalette()
    case .palette(let event):
      answer(event)
    case .keys(.lift(.palette)), .keys(.activate(.palette)):
      openPalette()
    case .showGestures:
      closeSettings()
      gesturesOpen = true
    case .closeGestures:
      gesturesOpen = false
    case .showLesson:
      gesturesOpen = false
      closeSettings()
      preferences.trackpadLessonDone = false
      stage?.pane.input.lessonAgain()
    case .openSaving:
      savingOpen = visit?.shown?.chrome.saving != nil
    case .closeSaving:
      savingOpen = false
    case .saveEnergy(let on):
      preferences.saveEnergy = on
    case .keys(.favorite(let key, let isOn)):
      // Held in the list of every key: on or off the favorites, as Customize Keys places it.
      let change = isOn ? KeyRowEditorEvent.move(key, to: .more, before: nil) : .remove(key)
      preferences.keyRow = KeyRowEditing.apply(change, to: preferences.keyRow)
    case .keys(.lift(.customize)), .keys(.activate(.customize)), .customizeKeys:
      keepLook(settings.open())
      openPages(MobileSettingsSession.customizeKeys)
    case .keyEditor(.newShortcut):
      settings.openShortcut(ShortcutDraft(new: UUID().uuidString))
    case .keyEditor(.editShortcut(.shortcut(let id))):
      if let shortcut = preferences.keyRow.shortcut(id) {
        settings.openShortcut(ShortcutDraft(editing: shortcut))
      }
    case .keyEditor(let change):
      preferences.keyRow = KeyRowEditing.apply(change, to: preferences.keyRow)
      stage?.pane.middleRests(at: nil)
    case .shortcutEditor(let change):
      answerShortcut(change)
    case .keys(let event):
      if event == .openSystemSettings {
        openSettings()
      }
      stage?.keys(event)
    case .strip(let event):
      stage?.strip(event)
    case .pictureRoom(let room):
      stage?.pane.room(room)
    case .openSystemSettings:
      openSettings()
    case .typed(let text):
      typed = text
    case .pairTyped:
      pairTyped()
    case .scan(.open):
      addMac()
    case .scan(.read(let code)):
      scan.read(code.text, paired: search.directory.paired)
    case .scan(.cancel):
      // Cancel while the sheet waits on the Mac just scanned withdraws the request, as the visit's own Cancel does:
      // only of a visit a scan began that its Mac hasn't let in.
      if scan.waits, let shown = visit?.shown, shown.scanned, !shown.letIn {
        send(.main(.viewer(.leave)))
      }
      scan.close()
    case .scan(.failed):
      scan.failed()
    case .scan(.otherWays):
      addMac(otherWays: true)
    case .scan(.typeName):
      scan.typeName()
    }
  }

  // Adding a Mac, in its sheet: whatever else is over the window gives way, one look begins, after any look under way
  // ends, so a Mac that turned sharing on since the last one is found nearby, and the sheet goes up, or turns where it
  // is up, to scan or with the other ways alone.
  private func addMac(otherWays: Bool = false) {
    closeSettings()
    clearWindow()
    lookForMacs(asked: true, afresh: true)
    if otherWays {
      scan.openOtherWays()
    } else {
      scan.open()
    }
  }

  // Opens the Mac a code is for, carrying the code. A paired Mac opens as Open opens it, its row chosen, expecting the
  // key it was paired with, so a code for another key ends saying so, with nothing dialled; it is dialled first at the
  // name the code gives, the newest word on where it is, as after a rename there, then where it is kept. Any other
  // pairs by the code where the person scanned, as a name typed does: its row is chosen if a look lists it; until one
  // does, or the Mac lets this device in and so says which it is, the visit shows on the page for adding a Mac.
  private func open(_ invite: Invite, of mac: PairedMac?) {
    guard let address = mac?.address ?? invite.address else {
      return
    }
    let choiceID = ListedMac.choiceID(key: mac?.key, address: address)
    let listed = search.directory.listed.first { $0.choiceID == choiceID || $0.id == address }
    chosen = listed.map { .mac(choiceID: $0.choiceID) } ?? .add
    front = .page
    aside = nil
    let dialled = invite.host ?? address
    let began = begins(at: .home) {
      visit?.connect(to: dialled, called: ScanController.name(invite, of: mac), expecting: mac?.key, invite: invite)
    }
    // The sheet waits only on a visit this scan began, told at once as the visit shows; a code for the Mac already
    // visited shows that visit, and the sheet comes down.
    if began, let shown = visit?.shown, shown.scanned {
      scan.wait(on: ScanVisit(scanned: true, letIn: shown.letIn, ended: shown.ended))
    } else {
      scan.close()
    }
  }

  // What stands over the window goes for what the person asked for there, which would wait unseen behind it: Actions,
  // Gestures and the card of what the device saves. Settings stays, as one of its own pages may be what was asked for,
  // and the sheet for adding a Mac, as it may turn to it: anything else closes them too.
  private func clearWindow() {
    answer(.close)
    gesturesOpen = false
    savingOpen = false
  }

  // Settings closes, ending what was under way in it, a name being changed kept as it shows.
  private func closeSettings() {
    keepLook(settings.close())
    recorder.stop()
  }

  // What the person did in the form for a shortcut of their own: Save keeps it, a new one at the middle's end; Delete
  // takes it off the row too; both go back to Customize Keys.
  private func answerShortcut(_ event: ShortcutEditorEvent) {
    guard let draft = settings.shortcut else {
      return
    }
    switch event {
    case .save:
      guard let shortcut = draft.shortcut else {
        return
      }
      preferences.keyRow = KeyRowEditing.save(shortcut, in: preferences.keyRow)
      settings.closeShortcut()
    case .delete:
      preferences.keyRow = KeyRowEditing.delete(draft.id, in: preferences.keyRow)
      settings.closeShortcut()
    case .name, .modifier, .key:
      settings.change(ShortcutEditorPresenter.answer(event, to: draft))
    }
  }

  // The pages open in Settings now. Leaving the control shortcut's page lets go of a shortcut being recorded there, so
  // the keys typed after are the page's in front; and a page opening over the first keeps this device's name as it
  // shows, as its field is out of sight.
  private func openPages(_ path: [MobileSettingsPage]) {
    if !path.isEmpty {
      keepLook(settings.keepDeviceName())
    }
    settings.show(path)
    if !settings.showsControlShortcut {
      recorder.stop()
    }
  }

  // Starts changing this device's name where it stands on Settings' first page, opening Settings there first if it
  // was closed or on another page. The draft begins as the name shown, the device's own where the person chose none,
  // so the field keeps its words as it takes the keyboard; left as the device's own, or empty, it is no name of the
  // person's. Asked again while the name is changed, it leaves what was typed.
  private func editDevice() {
    guard !settings.namesThisDevice else {
      return
    }
    if !settings.isOpen {
      keepLook(settings.open())
    }
    openPages([])
    let shown = MacLook(name: preferences.shownName)
    keepLook(settings.edit(MacEdit(.thisDevice, place: .onRow, own: kind.defaultName, look: shown)))
  }

  // Starts changing a paired Mac's name and icon from its row in the sidebar or its page beside it.
  private func editListed(_ id: String, at place: EditPlace) {
    guard let mac = search.directory.listed.first(where: { $0.id == id }), mac.pairedKey != nil else {
      keepLook(settings.answer(.save))
      return
    }
    keepLook(settings.edit(.renaming(mac, at: place, looks: preferences.macLooks)))
  }

  // Keeps a draft that was saved: this device's name, or a Mac's look among those chosen for the Macs.
  private func keepLook(_ kept: MacEdit?) {
    guard let kept else {
      return
    }
    switch kept.mac {
    case .thisDevice:
      preferences.name = kept.look.name
    case .other:
      preferences.macLooks = kept.shown(over: preferences.macLooks)
    }
  }

  // Keeps what the system's sidebar button, or the system itself, made of the list and the page, with the visit whose
  // picture has the window now. What the system only says back is not written again, so the window isn't drawn for
  // it.
  func keepColumns(_ made: MobileColumns) {
    let choice = MobileColumnsChoice(made: made, onStage: onStage)
    guard choice != columns else {
      return
    }
    columns = choice
  }

  // A press on the picture while the list of Macs covers it puts the list away, as a click beside a sidebar over a
  // page does, and goes no further.
  private func uncover() {
    if listCoversPicture {
      keepColumns(.page)
    }
  }

  // Control asked for while watching, from the card, the bar or the menu, puts away the list of Macs over the picture
  // first, so the picture takes the person's input as the bar and the ring say it does.
  private func uncoverToControl() {
    if visit?.shown?.chrome.chosen == .watching {
      uncover()
    }
  }

  // A Mac chosen in the list (``MobileSelection``): its page, a visit to another Mac going on behind it, or the visit
  // to it again with the list put away. Nothing for a row gone from the list meanwhile, as from one whose menu stood
  // open.
  private func select(_ id: String) {
    guard let mac = search.directory.listed.first(where: { $0.id == id }) else {
      return
    }
    // Its own page is asked for, not how a visit to it ended.
    if let shown = visit?.shown, shown.ended, shown.visits(mac) {
      visit?.send(.close)
    }
    let visiting = visit?.shown.flatMap { $0.ended ? nil : $0.choiceID }
    if forgetFailed?.id != mac.choiceID {
      forgetFailed = nil
    }
    chosen = .mac(choiceID: mac.choiceID)
    front = .page
    switch MobileSelection.of(mac.choiceID, visiting: visiting) {
    case .page:
      stepAside()
    case .picture:
      aside = nil
      keepColumns(.page)
    }
  }

  // The Mac of a visit nothing answered, once a look has heard it since.
  private var macHeardAgain: ListedMac? {
    visit?.shown.flatMap { search.heardAgain($0) }
  }

  // Closes the visit nothing answered, now that a look heard its Mac, so it doesn't come back once the Mac is silent
  // again. The Mac's own page takes its place, also where the visit showed on the page for adding a Mac, as one begun
  // by a name typed or a scan does.
  private func closeUnanswered(at mac: ListedMac) {
    if chosen == .add {
      chosen = .mac(choiceID: mac.choiceID)
    }
    visit?.send(.close)
  }

  // The visit under way shows again where it was left, the list put away: on its Mac's row, or, for a Mac no look
  // lists, where such a visit shows.
  private func showVisit() {
    guard let shown = visit?.shown, !shown.ended else {
      return
    }
    let mac = search.directory.listed.first(where: shown.visits)
    chosen = .mac(choiceID: mac?.choiceID ?? shown.choiceID)
    front = .page
    aside = nil
    keepColumns(.page)
  }

  // The visit just left gives the window, one column wide, to where ``LeaveLanding`` says. With room for both the
  // page beside the list stays the Mac's; a Mac added in the sheet that no look lists leaves nothing chosen.
  private func land() {
    if chosen == .add {
      chosen = nil
    }
    switch LeaveLanding.of(letIn: letIn, began: began) {
    case .home:
      front = .list
    case .page:
      front = .page
    }
  }

  /// The home comes in front, with no Mac chosen.
  func goHome() {
    front = .list
    chosen = nil
  }

  // A visit is asked for from `place`. Where it was opened is kept for when it is left, its Mac not yet having let
  // this device in, only if a new visit began: asked for the Mac already visited, that visit shows and keeps both.
  // Opened from its Mac's own page, or its row on the introduction's, that page stays for the moment a quick connect
  // takes; from anywhere else its page comes connecting from the first, never as the Mac's page before that shows.
  @discardableResult
  private func begins(at place: LeaveLanding, onItsPage: Bool = false, _ connect: () -> Void) -> Bool {
    let serial = visit?.shown?.serial
    connect()
    visited = visit?.shown?.choiceID
    guard visit?.shown?.serial != serial else {
      return false
    }
    began = place
    letIn = false
    forgetFailed = nil
    if !onItsPage {
      visit?.showConnecting()
    }
    return true
  }

  // Does what may bring the home in front of a page one column wide: the page slides away as it was, also where the
  // visit on it goes on.
  private func slidingAway(_ step: () -> Void) {
    guard oneColumn, pageInSight, front == .page else {
      step()
      return
    }
    let before = current
    stage?.pane.slidesAway = true
    step()
    leaving = front == .list ? before : nil
  }

  // The page just chosen takes the window from the visit under way, which goes on behind it; only a visit whose Mac
  // has a row to come back by steps aside, as one shown where it was asked for has no other place.
  private func stepAside() {
    guard let shown = visit?.shown, !shown.ended, search.directory.listed.contains(where: shown.visits) else {
      aside = nil
      return
    }
    aside = shown.opening
    // Another page takes the picture's place: its sound is muted at once, as at Back to the list. A sheet or the list
    // beside the picture covers it for a moment, and mutes nothing.
    visit?.muteSound()
  }

  // Opens the Mac of that row, which stays chosen.
  private func open(_ id: String) {
    guard let mac = search.directory.listed.first(where: { $0.id == id }) else {
      return
    }
    // A Mac paired in the sheet for adding one comes back to the home, which the sheet stood over; the sheet gives way
    // to the visit, whose page shows the code to compare.
    let place: LeaveLanding = front == .list || scan.isUp ? .home : .page
    scan.close()
    open(mac, from: place)
  }

  // Opens a listed Mac: its row chosen, its page in front, whatever stood aside put away, and its dial begun, at
  // `scale` once its picture draws where one is given. Leaving the visit lands at `place`.
  private func open(
    _ mac: ListedMac,
    from place: LeaveLanding,
    at scale: ViewerScale? = nil,
    counting first: FirstPicture = FirstPicture()
  ) {
    guard let address = mac.address else {
      return
    }
    let row = Chosen.mac(choiceID: mac.choiceID)
    let onItsPage = introducing || (chosen == row && (front == .page || !oneColumn))
    chosen = row
    front = .page
    aside = nil
    let dial = search.directory.opening(address)
    begins(at: place, onItsPage: onItsPage) {
      stage?.open(address, called: dial.name, expecting: dial.expecting, at: scale, counting: first)
    }
  }

  // Pairs with the Mac at the name or address typed, or opens it with no code when it is a paired Mac's stored
  // address. Its row is chosen if a look lists it; until one does, or the Mac lets this device in and so says which it
  // is, the visit shows where a Mac is added.
  private func pairTyped() {
    let directory = search.directory
    guard let address = directory.address(typed: typed, hasTunnel: search.hasTunnel) else {
      return
    }
    let dial = directory.opening(address)
    let choiceID = ListedMac.choiceID(key: dial.expecting, address: address)
    let listed = directory.listed.first { $0.choiceID == choiceID || $0.id == address }
    chosen = listed.map { .mac(choiceID: $0.choiceID) } ?? .add
    front = .page
    scan.close()
    aside = nil
    begins(at: .home) {
      visit?.connect(to: address, called: dial.name, expecting: dial.expecting, typed: true)
    }
  }

  // Whether the visit was to the Mac still typed in the field, and nothing answered it.
  private var typedUnanswered: Bool {
    guard let shown = visit?.shown, shown.typed, shown.unanswered else {
      return false
    }
    return TypedAddress.names(typed, dialled: shown.address)
  }

  // The choice, while it is still the visit's, goes on with the visit (``Chosen/following(_:to:)``). While it is the
  // page for adding a Mac the visit was typed on, it moves to its Mac's row once that Mac let this device in and is
  // listed: by then the visit says which Mac it is, as a look couldn't when it was typed; so does a visit a scan began.
  // A choice the person made over the visit stays theirs.
  private func chooseVisited() {
    let known = visited
    visited = visit?.shown?.choiceID
    guard let shown = visit?.shown else {
      return
    }
    let followed = chosen?.following(known, to: shown.choiceID)
    if followed != chosen {
      chosen = followed
    } else if chosen == .add, aside != shown.opening, shown.typed || shown.scanned, shown.letIn,
      let mac = search.directory.listed.first(where: shown.visits)
    {
      chosen = .mac(choiceID: mac.choiceID)
    }
  }

  // Forgets the Mac's key, its routes with it, and what was kept for it, then reads the paired list again.
  private func forget(_ id: String) {
    guard case .success(let device) = device,
      let mac = search.directory.paired.mac(choiceID: id)
    else {
      return
    }
    forgetFailed = nil
    // Unstructured: a tap hands the store one short change.
    Task {
      do throws(LinkError) {
        try await device.store.stopOpening(mac.key)
        slidingAway { forgot(mac, id: id) }
      } catch {
        couldNotForget(id, why: error.description)
      }
      let visit = visit
      read(paired: await device.store.macs, visit: visit)
    }
  }

  // A Forget that failed leaves the Mac paired, and its page says why: the page comes to the front if Forget was
  // asked from the Mac's row. A visit under way keeps the window, and the page says why once it shows.
  private func couldNotForget(_ id: String, why: String) {
    forgetFailed = (id, why)
    let visiting = visit?.shown.map { !$0.ended } ?? false
    guard !visiting, let mac = search.directory.listed.first(where: { $0.choiceID == id }) else {
      return
    }
    select(mac.id)
  }

  // What goes with a Mac's key once it is forgotten: the visit to it, left as Disconnect leaves it, which keeps its
  // zoom as it ends, then the name and icon chosen for it, the way fingers point on it, the zooms kept for its displays
  // and whether it types in Line, all also as kept at its address before it was paired.
  private func forgot(_ mac: PairedMac, id: String) {
    // Forget leaves at once, without waiting for a card that asks to bring what the Mac copied.
    if visit?.shown?.choiceID == id {
      visit?.disconnect()
      land()
      lookForMacs(asked: false)
    }
    settings.forgot(id)
    let rule = ForgetRule(extras: [.pointing, .zooms, .lines])
    rule.forget(mac, in: &preferences.macLooks)
    for cleared in rule.cleared(mac) {
      switch cleared.extra {
      case .pointing:
        preferences.pointing[cleared.key] = nil
      case .zooms:
        preferences.zooms[cleared.key] = nil
      case .lines:
        preferences.lines.remove(cleared.key)
      }
    }
    // Forgotten from its own page, the page gives way to the visit under way, or with none to the home, where the
    // Mac no longer is.
    if chosen == .mac(choiceID: id) {
      if let shown = visit?.shown, !shown.ended {
        showVisit()
      } else {
        front = .list
      }
    }
  }

  /// The paired Macs as kept now, then the look, only if the scene is still active once the list is read. One under way
  /// isn't started again, but one asked `afresh` runs once more after it ends. One that nobody asked for starts only if
  /// no visit has the stage. On the introduction's pages none starts before its last, as the first look brings up the
  /// system's Local Network question, and on that one only those asked for.
  ///
  /// - Parameters:
  ///   - asked: Whether the person asked for it, or the introduction's last page did.
  ///   - afresh: Whether it runs once more after one under way.
  func lookForMacs(asked: Bool, afresh: Bool = false) {
    // Unstructured: one short read of the paired list before the look, which runs on its own.
    Task {
      await look(asked: asked, afresh: afresh)
    }
  }

  private func look(asked: Bool, afresh: Bool) async {
    guard case .success(let device) = device else {
      return
    }
    let visit = visit
    let known = await device.store.knownMacs
    let paired = known ?? []
    if preferences.introduction.standing == .reading {
      preferences.introduction.resolve(paired: known.map { !$0.isEmpty })
    }
    read(paired: paired, visit: visit)
    if !pairedRead {
      letGoUnpaired(paired)
      pairedRead = true
      if paired.isEmpty {
        // With no Mac to list, the first thing in front is the home, which says how to add one.
        front = .list
      }
      #if DEBUG
        leftWaits = !settleGlanceOnList()
      #else
        leftWaits = true
      #endif
    }
    // Never while the scene is away, which it may have left during the read.
    guard isActive else {
      return
    }
    if leftWaits {
      leftWaits = false
      openLeft()
    }
    let introduction = preferences.introduction
    guard introduction.mayLook, asked || (introduction.isOver && visit?.shown?.ended != false) else {
      return
    }
    if afresh {
      search.lookAgain(as: device.identity)
    } else {
      search.look(as: device.identity)
    }
  }

  /// Looks for the Macs as the person pulls their list down, whose spinner stays until this returns: as the look ends,
  /// or once it has taken ``pullLasts``, the look going on without it.
  func pulled() async {
    await look(asked: true, afresh: false)
    let (search, clock) = (search, clock)
    let pause: @Sendable (Duration) async throws -> Void = { try await clock.sleep(for: $0) }
    _ = try? await withDeadline(Self.pullLasts, failure: LinkError.closed, cancelled: .closed, pause: pause) {
      () async throws(LinkError) in
      await search.lookEnds()
    }
  }

  // A list of a paired Mac's tailnet's Macs came during a visit, in place of the one it gave before: what the old one
  // alone named goes at once, also from the look under way, and the new one is looked for at once, so its Macs show
  // while the visit goes on.
  private func lookAgain() {
    search.keepOnTailnet(preferences.tailnets.macs(at: now()))
    guard preferences.introduction.mayLook, case .success(let device) = device else {
      return
    }
    search.lookAgain(as: device.identity)
  }

  // Takes in a read of the paired list: the directory and the names chosen, the Mac the visit got into, the one from
  // before the read, which may have ended during it, else one begun since, then the tailnets' lists kept. A Mac paired
  // on a page of the introduction whose visit is gone, as one left before its picture, ends it.
  private func read(paired: [PairedMac], visit before: Visit?) {
    if let looks = search.read(paired: paired, looks: preferences.macLooks) {
      preferences.macLooks = looks
    }
    // Paired again with a new key, a Mac is another one here, so nothing shows a change of the old one's name any more.
    if case .other(let id) = settings.editing?.mac, paired.mac(choiceID: id) == nil {
      settings.forgot(id)
    }
    if let visit = before ?? visit {
      search.reached(by: visit)
    }
    if !paired.isEmpty, visit?.shown == nil {
      finishIntroduction()
    }
    keepTailnets(of: paired)
  }

  // Only the lists of Macs still paired and under two weeks old are kept, and the Macs only other lists had go from
  // the list at once, each still listed under the name a kept list gives it.
  private func keepTailnets(of paired: [PairedMac]) {
    let today = now()
    preferences.tailnets.keep(only: paired.map(\.key), at: today)
    search.keepOnTailnet(preferences.tailnets.macs(at: today))
  }

  // A kept choice of a Mac that isn't paired is let go for the first Mac as the paired list is first read: kept, it
  // would move the choice to that Mac once a look lists it, after the window showed the first Mac. With none paired
  // any choice is, so the window opens on the welcome, unless a visit already shows by it.
  private func letGoUnpaired(_ paired: [PairedMac]) {
    guard !paired.isEmpty else {
      chosen = visit?.shown == nil ? nil : chosen
      return
    }
    guard case .mac(let choiceID) = chosen,
      paired.mac(choiceID: choiceID) == nil
    else {
      return
    }
    chosen = search.directory.listed.first.map { .mac(choiceID: $0.choiceID) }
  }

  // A scene made again soon after iOS ended Echo in the background opens the Mac it left at once, as Open would, at the
  // scale it left at; later, that Mac's page shows, with Open.
  private func openLeft() {
    guard let left = stage?.takeLeft(now: now()),
      let mac = search.directory.listed.first(where: { $0.choiceID == left.choiceID })
    else {
      return
    }
    open(mac, from: .home, at: left.scale)
  }

  // Whether a visit's picture has the window alone, where it has room for the list of Macs too.
  private var pictureAlone: Bool {
    !oneColumn && onStage != nil && !listCoversPicture
  }

  // Whether the list of Macs shows over the picture of a visit that has the window.
  private var listCoversPicture: Bool {
    listCoversPicture(steppedAside: steppedAside(in: search.directory.listed))
  }

  // Whether the list of Macs shows over the picture of a visit that has the window, the person having stepped aside
  // from it or not: never in a window one column wide, which shows the picture alone, whatever was made of the two
  // while it was wider.
  private func listCoversPicture(steppedAside: Bool) -> Bool {
    let onStage = onStage(steppedAside: steppedAside)
    return !oneColumn && onStage != nil && columns.columns(onStage: onStage) == .both
  }

  // The serial of the visit whose picture has the window now; nil while none has it, or the person stepped aside from
  // it to another page.
  private var onStage: Int? {
    onStage(steppedAside: steppedAside(in: search.directory.listed))
  }

  private func onStage(steppedAside: Bool) -> Int? {
    MobileColumnsChoice.onStage(visit?.shown, steppedAside: steppedAside, introducing: introducing)
  }

  // Whether the person stepped aside from the visit under way to another page, which shows in its place.
  //
  // - Parameter listed: The Macs listed, as the draw read them.
  private func steppedAside(in listed: [ListedMac]) -> Bool {
    guard let shown = visit?.shown else {
      return false
    }
    return shown.isSteppedAside(
      aside,
      chosen: chosen,
      visited: shown.listed(in: listed),
      in: listed,
      hasPaired: !search.directory.paired.isEmpty
    )
  }

  // The control shortcut, its recording, the remaps, and when the keys row shows, as Settings and the menu bar show
  // them.
  var keysChoice: MobileKeysChoice {
    MobileKeysChoice(
      keyboard: preferences.keyboard,
      recording: recorder.isRecording,
      typed: recorder.last,
      showKeys: preferences.showKeys,
      rowHelps: rowHelps,
      haptics: preferences.haptics,
      playsHaptics: playsHaptics,
      zoomsToType: preferences.zoomsToType,
      lineTyping: preferences.lineTyping,
      keyRow: preferences.keyRow,
      shortcut: settings.shortcut,
      mac: visit?.shown?.chrome.name
    )
  }

  // Whether the keys row shows over the visit's picture now.
  private var rowShows: Bool {
    switch rowShown(preferences.showKeys, covered: pictureCovered) {
    case .live, .dimmed: true
    case .hidden, .waiting: false
    }
  }

  // Whether the keys row would show over the visit's picture now, were `keys` the person's choice, with the picture
  // covered or not, and its input held by the command palette or not.
  private func rowShown(_ keys: ShowKeys, covered: Bool, held: Bool = false) -> KeyRowShown {
    guard let input = stage?.pane.input else {
      return .hidden
    }
    return KeyRowShown.of(
      SettledChrome.room(visit?.shown?.chrome, settled: input.settled),
      covered: covered,
      keys: keys,
      helps: rowHelps,
      sending: input.controlling || held,
      deck: input.roomIsTrackpad
    )
  }

  // What the bar's View menu holds after the visit's controls: what the menu bar has, where the device has none, with
  // the picture covered or not.
  func windowItems(covered: Bool) -> WindowItemsState {
    let menu = menu(covered: covered)
    return WindowItems.state(
      keys: menu.keysTitle,
      keyboard: keyboardItem(covered: covered),
      keyboardUp: stage?.pane.input.typing == true,
      pointing: menu.pointing,
      mac: menu.mac,
      menuBar: kind.menuBar
    )
  }

  // Show Keyboard or Hide Keyboard, while nothing on the stage brings Echo's keyboard up or puts it away, with the
  // picture covered or not.
  private func keyboardItem(covered: Bool) -> String? {
    guard let input = stage?.pane.input else {
      return nil
    }
    return WindowItems.keyboard(
      controls: visit?.shown?.chrome.chosen == .controlling,
      covered: covered,
      rowShows: preferences.showKeys.shows(helping: rowHelps),
      hardwareKeyboard: input.hardwareKeyboard,
      up: input.typing
    )
  }

  // Whether the keys row helps over the visit's picture now, so When I touch shows it.
  private var rowHelps: Bool {
    guard let input = stage?.pane.input else {
      return false
    }
    return KeyRowShown.helps(
      keyboardUp: input.typing || input.typed.shows,
      last: input.lastInput,
      hardwareKeyboard: input.hardwareKeyboard
    )
  }

  // The keys row as it shows, while it does, with the picture covered or not. The command palette's hold on the input
  // leaves it as it stood: the window draws it away as the palette comes into sight, on the curve the palette's
  // keyboard comes on, and back as it goes.
  private func keyRow(covered: Bool) -> KeyRowState? {
    let shown = rowShown(preferences.showKeys, covered: covered, held: palette.holds)
    guard shown == .live || shown == .dimmed, let pane = stage?.pane else {
      return nil
    }
    return KeyRowCapPresenter.state(
      pane.input.row,
      choice: preferences.keyRow,
      isEnabled: shown == .live,
      tip: pane.rowTip,
      middleStart: pane.middleStart,
      nudges: !preferences.keyRowNudged,
      typing: pane.input.typing,
      hardwareKeyboard: pane.input.hardwareKeyboard,
      line: pane.input.typed.line && pane.input.typed.keyboardUp && !pane.input.typed.secret
    )
  }

  // The strip of typed text over the keys row, while it shows: wherever the row would show with Always, so text that
  // waits stays in sight with Never too.
  private var strip: TypingStripState? {
    strip(covered: pictureCovered)
  }

  private func strip(covered: Bool) -> TypingStripState? {
    guard let input = stage?.pane.input, rowShown(.always, covered: covered) != .hidden else {
      return nil
    }
    let mac = visit?.shown?.chrome.name ?? ""
    var strip = KeyRowPresenter.strip(
      input.typed,
      mac: mac,
      sending: input.controlling,
      offersLine: preferences.lineTyping
    )
    strip?.veiled = inBackground
    return strip
  }

  // Help › Gestures, open on the way of pointing in use: the open Mac's, or with none open the one chosen for every
  // Mac, Trackpad where that is Automatically. The stage keeps the way its last Mac had after that Mac is closed, so
  // it is asked only while one is open.
  private var gestureList: GestureListState {
    let open = visit?.shown == nil ? nil : stage?.pane.input.touchMode
    return GestureListPresenter.state(
      preferences.keyboard,
      inUse: open ?? preferences.pointingDefault ?? .trackpad,
      dragLock: preferences.dragLock,
      here: kind.here
    )
  }

  // Whether the list of Macs, a page chosen in its place, Settings, Help › Gestures or the sheet for adding a Mac is
  // over a visit's picture, so nothing goes to the Mac meanwhile and the keys row goes. The list counts too while it is
  // the one in front in a window one column wide: whatever brings a visit's picture into sight puts its page in front.
  private var pictureCovered: Bool {
    pictureCovered(in: search.directory.listed)
  }

  // ``pictureCovered``, from the Macs listed as the draw read them, with the command palette or as if it weren't up.
  func pictureCovered(in listed: [ListedMac], palette counts: Bool = true) -> Bool {
    let aside = steppedAside(in: listed)
    return listCoversPicture(steppedAside: aside) || front == .list || aside || settings.isOpen || gesturesOpen
      || scan.isUp || (counts && palette.holds)
  }

  // Whether nothing goes to the Mac as something covers its picture: the above, or the saving mark's card.
  private var inputCovered: Bool {
    pictureCovered || savingOpen
  }

  /// The system's picker a palette row opened, while it is up.
  var picking: FilePicker? {
    pickRequest?.picker
  }

  /// Holds the picture's input, or gives it back, as the palette and a picker it opened stand now: at once, in the
  /// call that opened or closed them, rather than on the next turn as the window's follow would, so a key in the same
  /// batch as the palette's open never reaches the Mac. A picker is handed the hold before the palette lets it go.
  func holdInputNow() {
    stage?.pane.picker(picking != nil)
    visit?.cover(inputCovered)
  }

  // What decides the still on the home's card: the card in sight, the scene active, no sheet over the home, and
  // what a visit the Mac let in has in its picture's place.
  private var live: HomeLive {
    let chrome = visit?.shown.flatMap { $0.letIn && !$0.ended ? $0.chrome : nil }
    return HomeLive(
      cardInSight: cardInSight,
      sceneActive: isActive,
      covered: settings.isOpen || gesturesOpen || scan.isUp,
      picture: chrome.flatMap(HomeLive.picture),
      saving: chrome?.saving != nil
    )
  }

  // The visit on the stage, while there is one.
  var visit: Visit? {
    stage?.visit
  }
}
