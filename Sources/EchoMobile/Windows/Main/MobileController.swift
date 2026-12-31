import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Observation
import SwiftUI

/// The window on iOS. It keeps the row the person chose and whether the list or its page is in front, in the
/// preferences, as ``MobileNavigation`` says; opens and leaves the stage's visits; looks for the Macs as the scene
/// becomes active with no visit under way, as a visit is left and as the person asks; and decides what is over the
/// window at once, so nothing goes to the Mac while its picture is covered (``WindowCovers``). A page chosen while a
/// visit is under way shows in its place, and the visit goes on behind it until the person shows it again; only another
/// Mac's Open lets it go. A scene made again soon after iOS ended Echo opens the Mac it left, as ``SceneRule`` says.
/// Settings, the keys over the picture, the Macs and a picker's files each have a type of their own, which this one
/// makes and hands what it knows of the rest.
@Observable
final class MobileController {
  // Where the window stands. A step is taken on a copy and written back, and an equal value is told to nobody, so one
  // that changes nothing doesn't draw the window.
  var navigation: MobileNavigation {
    get { standing }
    set { standing = newValue }
  }
  // The choice is written to the preferences only as it changes, and a page that comes in front slides away no more.
  private var standing: MobileNavigation {
    didSet {
      if standing.choice != oldValue.choice {
        preferences.choice = standing.choice
        if standing.choice.front == .page {
          leaving = nil
        }
      }
    }
  }
  // Whether the paired Macs have been read since the window opened, so the rows and the choice are known.
  private(set) var pairedRead = false
  // Whether the Mac a scene made again left is still to open, as the scene went away while the paired Macs were read:
  // it opens as the scene is active again.
  @ObservationIgnored private var leftWaits = false
  // Why the last Forget failed and for which Mac, by its choice id, which the Mac's page says until another page is
  // chosen, a Mac is opened or Forget is asked again.
  private var forgetFailed: (id: String, why: String)?
  private(set) var gesturesOpen = false
  /// The command palette: whether it is open, what is typed in it, and the row run while it leaves.
  var palette = PaletteSession()
  /// Full screen, as the person has it now.
  var fullScreen = FullScreen()
  // Whether a hardware keyboard is attached as GameController or Echo's own keyboard last told, for a window with no
  // stage.
  private var keyboardAttached = false
  // Whether the card of the bar's saving mark is open: the person opened it from the mark, and neither they nor the
  // mark's going has shut it.
  private var savingOpen = false
  // A Mac's Tailscale name or address as typed on the page for adding a Mac.
  var typed = ""
  // Whether the home's card of the Mac open here is in sight, as the view last said.
  private var cardInSight = false
  // Whether the page is in sight, as the view last said.
  private var pageInSight = false
  // The visit full screen was last decided for, by its opening.
  @ObservationIgnored var fullScreenOpening: Int?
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
  /// Settings, and the names and icons changed on the window too.
  let settings: MobileSettingsController
  /// The keys over the visit's picture, while there is a stage.
  let keys: VisitKeys?
  /// The system's picker a row of the palette opened, while there is a stage.
  let picks: PickedFiles?
  /// The Macs this device knows, and the look for the rest.
  let macs: MobileMacs
  @ObservationIgnored let kind: DeviceKind
  @ObservationIgnored let preferences: MobilePreferences
  // What the person feels of the window: a code read.
  @ObservationIgnored private let haptics: Haptics
  // Opens Echo's page in the system's Settings.
  @ObservationIgnored let openSettings: @MainActor @Sendable () -> Void
  // Follows keyboards being attached and going, for as long as the window lives.
  @ObservationIgnored private var keyboards: Task<Void, Never>?
  // What the window follows of itself, its stage and its visit, which stops as it goes.
  @ObservationIgnored private var followings: [Following] = []
  // Whether the scene is active, as a look that nobody asked for starts only then, and a still of the visit's
  // picture is made for the home's card only then.
  private(set) var isActive = false
  // Whether the scene is in the background, where the typing row hides what is typed before the system's snapshot.
  private var inBackground = false
  @ObservationIgnored let clock: any Clock<Duration>
  // The date and time now, which when a Mac was last opened and when a visit was left are read against.
  @ObservationIgnored let now: @MainActor @Sendable () -> Date
  #if DEBUG
    // An ask from outside the window to show a Mac, kept until it is settled: the time since it came, and when in that
    // time the paired Macs were read, where it came before they were.
    @ObservationIgnored var glanceKept: (ask: GlanceAsk, since: @Sendable () -> Duration, listRead: Duration?)?
  #endif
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
    self.kind = kind
    self.preferences = preferences
    standing = MobileNavigation(preferences.choice)
    openSettings = seams.openSettings
    clock = seams.clock
    now = seams.now
    haptics = Haptics(now: seams.clock.elapsed(), player: seams.haptics) { [playsHaptics = seams.playsHaptics] in
      playsHaptics && preferences.haptics
    }
    scan = ScanController(seams: seams, haptics: haptics)
    settings = MobileSettingsController(
      preferences: preferences,
      kind: kind,
      playsHaptics: seams.playsHaptics,
      version: seams.version,
      listening: seams.listening
    )
    let known: ThisDevice? = if case .success(let known) = device { known } else { nil }
    macs = MobileMacs(device: known, search: search, preferences: preferences, clock: seams.clock, now: seams.now)
    guard let known else {
      (stage, keys, picks) = (nil, nil, nil)
      // There is no key to pair with, so nothing to set up.
      preferences.introduction.setAside()
      scan.accepted = { [weak self] in self?.open($0, of: $1) }
      return
    }
    // The stage is made before this controller is whole, so what it calls finds the controller once it is.
    weak var owner: MobileController?
    let hooks = StageHooks(
      uncover: { owner?.uncover() },
      openPalette: { owner?.openPalette() },
      slid: { owner?.slid($0, isOut: $1) },
      touched: { owner?.touchedMac() },
      pinchedOut: { owner?.pinchedOut() },
      triedWatched: { owner?.triedWatched() },
      visitChanged: { [store = known.store] in
        let owner = owner
        if let visit = owner?.visit {
          owner?.search.ended(visit)
        }
        // Unstructured: one short read of the paired list, as a visit pairs, ends or forgets a key, after which the
        // choice follows the visit to its Mac's row.
        Task {
          let paired = await store.macs
          owner?.read(paired: paired)
          owner?.visitMoved()
        }
      },
      heardTailnet: { owner?.macs.heardTailnet() }
    )
    let stage = StageController(device: known, kind: kind, preferences: preferences, seams: seams, hooks: hooks)
    self.stage = stage
    keys = VisitKeys(stage: stage, preferences: preferences)
    picks = PickedFiles(stage: stage) { owner?.holdInputNow() }
    owner = self
    scan.accepted = { owner?.open($0, of: $1) }
    followings =
      followStage() + followSpeech(seams.announce) + followVisit() + followIntroduction() + followFullScreen()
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

  // Has the stage's input and its keys row follow what is over the picture, and the Mac asked for what is open here.
  private func followStage() -> [Following] {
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
    let windows = follow { [weak self] in
      self?.showsWindows ?? false
    } apply: { [weak self] _ in
      self?.tellNamed()
    }
    let last = follow { [weak self] in
      self?.visit?.named.opensLast ?? false
    } apply: { [weak self] opens in
      if opens {
        self?.openLast()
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
    return [covered, row, windows, last, lit]
  }

  // Has VoiceOver say what shows on the window that nothing else would draw it to.
  private func followSpeech(_ announce: @escaping @MainActor @Sendable (String) -> Void) -> [Following] {
    // The strip's note is read as it shows, once.
    var said: String?
    let stripNote = follow { [weak self] in
      self.flatMap { $0.strip(covered: $0.pictureCovered)?.announced }
    } apply: { note in
      if let note, note != said {
        announce(note)
      }
      said = note
    }
    // The files card's end, or what waits for the person on it, is read once for each transfer or offer, as the
    // person can see it (``CardAnnouncing``).
    let card = follow { [weak self] in
      self?.visit?.announcement
    } apply: { said in
      if let said {
        announce(said.words)
      }
    }
    // What the scan sheet says of a read, or of a camera taken away. Those two alone are followed, as the rest of the
    // sheet's facts would have it read again.
    let scanNote = follow { [weak self] in
      self.flatMap { MobilePresenter.scanNote($0.scan.refused, interrupted: $0.scan.interrupted) }
    } apply: { note in
      if let note {
        announce(note)
      }
    }
    return [stripNote, card, scanNote]
  }

  // Has the window follow its visit: what is open over it, where it stands and the still of its picture.
  private func followVisit() -> [Following] {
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
      navigation.wasLetIn()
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
      self.map { $0.navigation.pictureIsBehind(onStage: $0.onStage) } ?? false
    } apply: { [weak self] behind in
      if behind {
        self?.navigation.bringForward()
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
    return [savingGone, wasLetIn, scanVisit, still, widened, heardAgain]
  }

  /// A hardware keyboard was attached, or the last one went, as GameController or Echo's own keyboard tells
  /// (``KeyboardShown``), which the stage's input follows (``StageInput/hardwareKeyboard``). Only a change counts: told
  /// a keyboard is attached while one already was, the row stays as the person last had it.
  ///
  /// - Parameter attached: Whether a hardware keyboard is attached now.
  func keyboard(attached: Bool) {
    if attached != hardwareKeyboard {
      Log.stage.notice("A hardware keyboard \(attached ? "is attached" : "went", privacy: .public)")
    }
    keyboardAttached = attached
    stage?.pane.input.hardwareKeyboard = attached
  }

  /// Whether the visit's Mac has let this device in since it was opened, also once that visit was left.
  var letIn: Bool {
    navigation.letIn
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
    var shown = visit?.shown
    if talks {
      shown?.chrome.sound?.isEnabled = false
    }
    return MobilePresenter.state(
      directory: DirectoryFacts(
        macs: listed,
        paired: search.directory.paired,
        pages: pages,
        looks: looks,
        looking: search.isLooking,
        localNetworkOff: search.localNetworkOff,
        hasTunnel: search.hasTunnel,
        hasKey: stage != nil,
        pairedRead: pairedRead
      ),
      selection: SelectionFacts(
        chosen: navigation.choice.chosen,
        aside: navigation.aside,
        editing: settings.editing,
        forgetFailed: forgetFailed,
        typed: typed,
        scan: scan.facts,
        front: navigation.choice.front,
        columns: navigation.columns
      ),
      visit: shown,
      picture: stage?.pane.pictureFacts ?? PictureFacts(),
      overlays: OverlayFacts(
        settings: settings.state(macs: listed, looks: looks, visit: visit?.shown, keys: keysChoice),
        gestures: gesturesOpen ? gestureList : nil,
        savingOpen: savingOpen,
        keys: keyRow(covered: pictureCovered(in: listed, palette: false)),
        strip: strip(covered: covered),
        windowItems: windowItems(covered: covered),
        palette: paletteState(listed: listed),
        fullScreen: fullScreenFacts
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
        picks: preferences.pointing,
        startsInControl: preferences.startsInControl
      ),
      introduction: introductionFacts(listed: listed, looks: looks)
    )
  }

  /// The scene's title: the visited Mac's name while a visit is under way, as its menu is named; nil, for the app's
  /// name, otherwise.
  var sceneTitle: String? {
    visit?.macMenuName
  }

  /// What the menu bar shows: the View menu's items, and the Mac's menu while a visit is under way.
  var menu: MobileMenuState {
    var menu = menu(covered: pictureCovered)
    menu.open = open
    menu.looksAgain = looksAgain
    let covers = covers
    // Behind a sheet ⌘= can't answer (``WindowMenu``), so the picture's size stays as it is with its other keys too.
    menu.scaleOn = menu.scaleOn && covers.isClear
    menu.opensPalette = menu.settingsOn && covers.mayOpen
    return menu
  }

  // What Open in File does on the page in front: nothing while a visit is under way or something is over the window.
  // The page is the window's own as it draws, so ``menu(covered:)``, which that draw reads, never asks for it.
  private var open: MainEvent? {
    guard visit?.shown?.ended != false, navigation.showsPage, covers.mayOpen else {
      return nil
    }
    return current.stage.open
  }

  // Whether Look Again in View applies: none runs yet, and what it finds has a place in sight, as on the list of Macs,
  // a page in the picture's place and the sheet for adding a Mac, also behind Actions, which shows its key.
  private var looksAgain: Bool {
    guard stage != nil, !search.isLooking, !covers.coversWindow else {
      return false
    }
    let onStage = onStage
    return scan.isUp || navigation.choice.front == .list || onStage == nil || navigation.listCovers(onStage: onStage)
  }

  /// What of Echo's is up over the window now, for every answer that turns on it.
  var covers: WindowCovers {
    WindowCovers(
      introduction: introducing,
      settings: settings.isOpen,
      naming: settings.editing != nil,
      gestures: gesturesOpen,
      scan: scan.isUp,
      picker: picking != nil,
      saving: savingOpen,
      actions: palette.isOpen,
      actionsHold: palette.holds
    )
  }

  // What the menu bar shows, with the picture covered or not.
  func menu(covered: Bool) -> MobileMenuState {
    let covers = covers
    return MobileMenuPresenter.state(
      viewer: visit?.menu,
      visit: visit?.shown,
      keys: keysChoice,
      keyboard: keys?.keyboardItem(covered: covered),
      pointing: stage?.pane.input.touchMode,
      covered: covered || covers.restsMenu,
      addsMac: stage != nil && covers.addsMac,
      keysDown: stage?.pane.input.commandKeysDown ?? [],
      introducing: introducing,
      isFullScreen: fullScreen.isOn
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
      settings.keepDeviceName()
    }
    if isActive {
      #if DEBUG
        settleGlance()
      #endif
      returnToIntroduction()
      lookForMacs(asked: false)
    }
  }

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
    case .main(.viewer(.wantSound)) where talks:
      // The Mac's sound would be heard as words.
      break
    case .main(.viewer(.scanAgain)):
      send(.main(.viewer(.leave)))
      scan.open()
    case .main(.viewer(.openSystemSettings)):
      openSettings()
    case .main(.viewer(.again)) where typedUnanswered:
      // Tailscale may be on by now, or the Mac heard on this network, so the name typed may lead elsewhere.
      pairTyped()
    case .main(.viewer(let event)):
      if event == .again || event == .pairAgain, visit?.shown?.ended == true {
        navigation.startsAgain()
      }
      if event == .control || event == .toggleControl {
        uncoverToControl()
      }
      if case .showDisplay = event, let pane = stage?.pane, pane.chosenWindow?.isReached == false {
        // A window waited for on a display that never came on isn't gone to there; a window opened with this display is
        // chosen after it.
        pane.leaveWindow()
      }
      // No look starts by itself as the visit is changed, so the Macs still read as they did before it; only a list of
      // a tailnet's Macs heard during it starts one.
      let wasShown = visit?.shown != nil
      slidingAway {
        visit?.send(event)
        if wasShown, visit?.shown == nil {
          visitLeft()
        }
      }
    case .main(.edit(.mac(let id), let place)) where place != .inPlace:
      settings.edit(search.directory.listed.first { $0.id == id }, at: place)
    case .main(.editor(let change)):
      settings.answer(change)
    case .main(.lookAgain):
      lookForMacs(asked: true)
    case .main(.introduction(let event)):
      answer(event)
    case .main(.toggleFullScreen):
      toggleFullScreen()
    case .fullScreen(let event):
      answer(event)
    case .main(.toggleSidebar), .main(.dismissSidebarOverlay), .main(.stay),
      .main(.confirmSwitch), .main(.edit), .main(.forget):
      // The Mac's alone.
      break
    case .openControlling(let id):
      open(id, controlling: true)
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
      navigation.laidOut(oneColumn: one)
      leaving = nil
    case .goBack:
      let inSight = current.bar != nil
      slidingAway {
        if navigation.backLeaves(visit?.shown, inSight: inSight, in: search.directory.listed) {
          send(.main(.viewer(.leave)))
        }
        fullScreen.leave()
        visit?.opensToWatch()
        backToList()
      }
    case .columns(let made):
      // In full screen the Mac has the window, and what the system makes of the two as it turns changes nothing.
      if current.fullScreen == nil {
        keepColumns(made)
      }
    case .openSettings:
      settings.open()
    case .closeSettings:
      settings.close()
    case .settingsPath(let path):
      settings.show(path)
    case .deviceName:
      settings.editDevice()
    case .settings(.editor(let change)):
      settings.answer(change)
    case .settings(.forgetOpened(let id)):
      forget(id)
    case .settings(.recordShortcut), .settings(.resetShortcut), .settings(.picture(.saveEnergy)),
      .settings(.startInControl), .name, .remaps, .showKeys, .haptics, .zoomToType, .lineTyping, .talkSize,
      .talkLanguage, .periodEscapes, .swipeKey, .pointing, .macPointing, .trackingSpeed, .leftHanded, .dragging,
      .sentFiles, .saveEnergy:
      settings.choose(event)
    case .settings:
      // The rows only the Mac's Settings has, too many to name here.
      break
    case .macPage(let id):
      settings.close()
      select(id)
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
      settings.close()
      gesturesOpen = true
    case .closeGestures:
      gesturesOpen = false
    case .showLesson:
      gesturesOpen = false
      settings.close()
      preferences.trackpadLessonDone = false
      stage?.pane.input.lessonAgain()
    case .openSaving:
      savingOpen = visit?.shown?.chrome.saving != nil
    case .closeSaving:
      savingOpen = false
    case .keys(.favorite(let key, let isOn)):
      // Held in the list of every key: on or off the favorites, as Customize Keys places it.
      settings.arrange(isOn ? .move(key, to: .more, before: nil) : .remove(key))
    case .keys(.lift(.windows)), .keys(.activate(.windows)):
      send(.keys(.windows(.toggle)))
    case .keys(.lift(.lastWindow)), .keys(.activate(.lastWindow)):
      visit?.openLast()
    case .keys(.windows(let event)):
      answer(event)
    case .keys(.lift(.customize)), .keys(.activate(.customize)), .customizeKeys:
      settings.open()
      settings.show(MobileSettingsSession.customizeKeys)
    case .keyEditor(.newShortcut):
      settings.newShortcut()
    case .keyEditor(.editShortcut(.shortcut(let id))):
      settings.editShortcut(id)
    case .keyEditor(let change):
      settings.arrange(change)
      stage?.pane.middleRests(at: nil)
    case .shortcutEditor(let change):
      settings.answer(change)
    case .keys(let event):
      if event == .openSystemSettings {
        openSettings()
      }
      stage?.keys(event)
    case .strip(let event):
      stage?.strip(event)
    case .pictureRoom(let room):
      stage?.pane.room(room)
      fullScreen.types(room.fills && room.row != nil)
    case .openSystemSettings:
      openSettings()
    case .typed(let text):
      typed = text
    case .pairTyped:
      pairTyped()
    case .scan(let event):
      answer(event)
    }
  }

  // What stands over the window goes for what the person asked for there, which would wait unseen behind it: Actions,
  // Gestures and the card of what the device saves. Settings stays, as one of its own pages may be what was asked for,
  // and the sheet for adding a Mac, as it may turn to it: anything else closes them too.
  func clearWindow() {
    answer(PaletteEvent.close)
    gesturesOpen = false
    savingOpen = false
  }

  // Keeps what the system's sidebar button, or the system itself, made of the list and the page. What the system only
  // says back changes nothing, so the window isn't drawn for it.
  func keepColumns(_ made: MobileColumns) {
    navigation.keep(made, onStage: onStage)
  }

  // A press on the picture while the list of Macs covers it puts the list away, as a click beside a sidebar over a
  // page does, and goes no further.
  func uncover() {
    navigation.uncover(onStage: onStage)
  }

  // Control asked for while watching, from the card, the bar or the menu, puts away the list of Macs over the picture
  // first, so the picture takes the person's input as the bar and the ring say it does.
  private func uncoverToControl() {
    if visit?.shown?.chrome.chosen == .watching {
      uncover()
    }
  }

  // A Mac chosen in the list. Its own page is asked for, not how a visit to it ended, so that visit is closed first;
  // and why a Forget failed stays only with its own Mac's page. Nothing for a row gone from the list meanwhile, as from
  // one whose menu stood open. One being opened to control is only watched from here, as its card's Watch asks,
  // unless Start in Control is on.
  func select(_ id: String) {
    visit?.opensToWatch()
    let listed = search.directory.listed
    guard let mac = listed.first(where: { $0.id == id }) else {
      return
    }
    if let shown = visit?.shown, shown.ended, shown.visits(mac) {
      visit?.send(.close)
    }
    if forgetFailed?.id != mac.choiceID {
      forgetFailed = nil
    }
    sound(navigation.select(mac, over: visit?.shown, in: listed, introducing: introducing))
  }

  // The Mac of a visit nothing answered, once a look has heard it since.
  private var macHeardAgain: ListedMac? {
    visit?.shown.flatMap { search.heardAgain($0) }
  }

  // Closes the visit nothing answered, now that a look heard its Mac, so it doesn't come back once the Mac is silent
  // again. The Mac's own page takes its place.
  private func closeUnanswered(at mac: ListedMac) {
    navigation.heardAgain(mac)
    visit?.send(.close)
  }

  func showVisit() {
    navigation.showVisit(visit?.shown, in: search.directory.listed, introducing: introducing)
  }

  func backToList() {
    sound(navigation.backToList())
  }

  // The visit was left: the window lands, and the Macs are looked for, as no look started by itself during it.
  private func visitLeft() {
    fullScreen.leave()
    navigation.left()
    lookForMacs(asked: false)
  }

  // Does what a step says becomes of the visit's sound.
  private func sound(_ sound: MobileNavigation.Sound) {
    if sound == .muted {
      visit?.muteSound()
    }
  }

  /// The home comes in front, with no Mac chosen.
  func goHome() {
    sound(navigation.goHome())
  }

  // A visit is asked for from `place`. Why a Forget failed goes only if a new one began. Opened from its Mac's own
  // page, or its row on the introduction's, that page stays for the moment a quick connect takes; from anywhere else
  // its page comes connecting from the first, never as the Mac's page before that shows.
  @discardableResult
  func begins(from place: MobileFront, onItsPage: Bool = false, _ connect: () -> Void) -> Bool {
    let serial = visit?.shown?.serial
    connect()
    guard navigation.begin(visit?.shown, after: serial, from: place) else {
      return false
    }
    forgetFailed = nil
    if !onItsPage {
      visit?.showConnecting()
    }
    return true
  }

  // Does what may bring the home in front of a page one column wide: the page slides away as it was, also where the
  // visit on it goes on.
  private func slidingAway(_ step: () -> Void) {
    guard navigation.oneColumn, pageInSight, navigation.choice.front == .page else {
      step()
      return
    }
    let before = current
    stage?.pane.slidesAway = true
    step()
    leaving = navigation.choice.front == .list ? before : nil
  }

  // Opens the Mac of that row, which stays chosen, to watch, or `controlling` it once its picture shows.
  private func open(_ id: String, controlling: Bool = false) {
    guard let mac = search.directory.listed.first(where: { $0.id == id }) else {
      return
    }
    // The sheet for adding a Mac gives way to the visit, whose page shows the code to compare.
    let place = navigation.opensFrom(sheetIsUp: scan.isUp)
    scan.close()
    open(mac, from: place, controlling: controlling)
  }

  // Opens a listed Mac: its row chosen, its page in front, whatever stood aside put away, and its dial begun, at
  // `scale` once its picture draws where one is given, and controlled from then where asked. Leaving the visit lands at
  // `place`.
  func open(
    _ mac: ListedMac,
    from place: MobileFront,
    at scale: ViewerScale? = nil,
    controlling: Bool = false,
    counting first: FirstPicture = FirstPicture()
  ) {
    guard let address = mac.address else {
      return
    }
    let onItsPage = introducing || navigation.showsPage(of: mac)
    navigation.open(mac)
    let dial = search.directory.opening(address)
    begins(from: place, onItsPage: onItsPage) {
      stage?
        .open(
          address,
          called: dial.name,
          expecting: dial.expecting,
          at: scale,
          controlling: controlling,
          counting: first
        )
    }
  }

  private func visitMoved() {
    navigation.visitMoved(to: visit?.shown, in: search.directory.listed)
  }

  // Forgets the Mac's key, its routes with it, and what was kept for it, then reads the paired list again.
  private func forget(_ id: String) {
    guard let device = macs.device, let mac = search.directory.paired.mac(choiceID: id) else {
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
      read(paired: await device.store.macs)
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
  // zoom as it ends, then what every front end keeps for it, the way fingers point on it and whether it types in Line,
  // all also as kept at its address before it was paired.
  private func forgot(_ mac: PairedMac, id: String) {
    // Forget leaves at once, without waiting for a card that asks to bring what the Mac copied.
    if visit?.shown?.choiceID == id {
      visit?.disconnect()
      visitLeft()
    }
    settings.forgot(id)
    preferences.shared.forget(mac)
    for key in ForgetRule.keys(of: mac) {
      preferences.pointing[key] = nil
      preferences.lines.remove(key)
    }
    let listed = search.directory.listed
    sound(navigation.forgot(id, over: visit?.shown, in: listed, introducing: introducing))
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
    guard let device = macs.device else {
      return
    }
    let known = await device.store.knownMacs
    let paired = known ?? []
    if preferences.introduction.standing == .reading {
      preferences.introduction.resolve(paired: known.map { !$0.isEmpty })
    }
    read(paired: paired)
    if !pairedRead {
      pairedRead = true
      sound(navigation.pairedRead(paired, over: visit?.shown, in: search.directory.listed))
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
    macs.look(afresh: afresh)
  }

  /// Looks for the Macs as the person pulls their list down, whose spinner stays until this returns: as the look ends,
  /// or once it has taken ``MobileMacs/pullLasts``, the look going on without it.
  func pulled() async {
    await look(asked: true, afresh: false)
    await macs.lookEnds()
  }

  // Takes in a read of the paired list. A Mac paired on a page of the introduction whose visit is gone, as one left
  // before its picture, ends it.
  private func read(paired: [PairedMac]) {
    macs.take(paired, visit: visit)
    settings.read(paired)
    if !paired.isEmpty, visit?.shown == nil {
      finishIntroduction()
    }
  }

  // A scene made again soon after iOS ended Echo in the background opens the Mac it left at once, as Open would, at the
  // scale it left at; later, that Mac's page shows, with Open.
  private func openLeft() {
    guard let left = stage?.takeLeft(now: now()),
      let mac = search.directory.listed.first(where: { $0.choiceID == left.choiceID })
    else {
      return
    }
    open(mac, from: .list, at: left.scale)
  }

  // The visit whose picture has the window now, by its opening, if one does.
  var onStage: Int? {
    navigation.onStage(
      visit?.shown,
      in: search.directory.listed,
      hasPaired: !search.directory.paired.isEmpty,
      introducing: introducing
    )
  }

  /// The keyboard's choices, as Settings and the menu bar show them.
  var keysChoice: MobileKeysChoice {
    settings.keys(rowHelps: rowHelps, mac: visit?.shown?.chrome.name)
  }

  /// Whether the keys row shows over the visit's picture now.
  var rowShows: Bool {
    keys?.rowShows(covered: pictureCovered, fullScreen: fullScreen.isOn) ?? false
  }

  // Whether the person talks to type now.
  var talks: Bool {
    stage?.talk.isOn == true
  }

  // Whether the keys row helps over the visit's picture now, so When I touch shows it.
  private var rowHelps: Bool {
    keys?.helps ?? false
  }

  // What the bar's View menu holds after the visit's controls: what the menu bar has, where the device has none, with
  // the picture covered or not.
  func windowItems(covered: Bool) -> WindowItemsState {
    let menu = menu(covered: covered)
    var items = WindowItems.state(
      keys: menu.keysTitle,
      keyboard: keys?.keyboardItem(covered: covered),
      keyboardUp: stage?.pane.input.keyboardAsked == true,
      pointing: menu.pointing,
      mac: menu.mac,
      windows: keys?.windowsButton,
      rowHoldsWindows: keys?.rowHoldsWindows ?? false,
      menuBar: kind.menuBar
    )
    items.fullScreen = menu.fullScreen
    items.isFullScreen = fullScreen.isOn
    return items
  }

  /// The keys row as it shows, while it does, with the picture covered or not.
  func keyRow(covered: Bool) -> KeyRowState? {
    keys?.row(covered: covered, fullScreen: fullScreen.isOn, held: palette.holds)
  }

  private func strip(covered: Bool) -> TypingStripState? {
    keys?.strip(covered: covered, veiled: inBackground)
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
      fullScreen: preferences.fullScreen,
      here: kind.here
    )
  }

  // Whether the list of Macs, a page chosen in its place or something over the window covers a visit's picture, so
  // nothing goes to the Mac meanwhile and the keys row goes.
  var pictureCovered: Bool {
    pictureCovered(in: search.directory.listed)
  }

  // ``pictureCovered``, from the Macs listed as the draw read them, with the command palette or as if it weren't up.
  func pictureCovered(in listed: [ListedMac], palette counts: Bool = true) -> Bool {
    pageCovers(in: listed) || covers.coversPicture(actions: counts)
  }

  // Whether nothing goes to the Mac as something covers its picture: the above, or the saving mark's card.
  private var inputCovered: Bool {
    pageCovers(in: search.directory.listed) || covers.coversInput
  }

  // Whether the window's own list of Macs, or a page chosen in its place, is over a visit's picture.
  private func pageCovers(in listed: [ListedMac]) -> Bool {
    let hasPaired = !search.directory.paired.isEmpty
    return navigation.covers(visit?.shown, in: listed, hasPaired: hasPaired, introducing: introducing)
  }

  /// The system's picker a palette row opened, while it is up.
  var picking: FilePicker? {
    picks?.picker
  }

  /// What the system's picker gave (``PickedFiles/picked(_:)``).
  ///
  /// - Parameter dropped: The files picked; nil for none.
  func picked(_ dropped: Dropped?) {
    picks?.picked(dropped)
  }

  /// The system's Files picker failed.
  func pickFailed() {
    picks?.failed()
  }

  /// Settings' recorder for the control shortcut.
  var recorder: MobileShortcutRecorder {
    settings.recorder
  }

  /// The look for the Macs.
  var search: MacSearch {
    macs.search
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
      covered: covers.isUnderSheet,
      picture: chrome.flatMap(HomeLive.picture),
      saving: chrome?.saving != nil
    )
  }

  // The visit on the stage, while there is one.
  var visit: Visit? {
    stage?.visit
  }
}
