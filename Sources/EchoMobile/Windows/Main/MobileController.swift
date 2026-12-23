import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Observation
import SwiftUI

/// The window on iOS: the look for the Macs, run each time the scene becomes active with no visit under way, as the
/// person leaves a visit and on Look Again, and stopped as the scene goes to the background; the row the person chose,
/// whether the list or its page is in front, whether the list shows beside the page, the stage's visits, and Settings,
/// with the pages open in it. A paired Mac's row renames it and forgets it from its menu, as its page does;
/// a Forget that fails shows the Mac's page, which says why. The choice is kept in the preferences, so it
/// opens on the last one, and shows nothing chosen until the paired Macs are read; once they are, a scene made again
/// soon after iOS ended Echo opens the Mac it left, as ``SceneRule`` says. Add a Mac or another Mac's page chosen while
/// a visit is under way shows in its place, and the visit goes on behind it until the person shows it again from the
/// home's card, which holds a small still of its picture, made only while ``HomeLive`` wants one; only another Mac's
/// Open lets it go, disconnecting it as that Mac opens. Where the window stands through all of it, and where leaving a
/// visit lands, is ``MobileNavigation``'s. The list of Macs, a page chosen over a visit's picture, or Settings over it
/// covers it, so nothing goes to the Mac meanwhile, and the keys row hides (``KeyRowShown``); so does Help › Gestures.
/// A tap on the picture under the list puts the list away. The card of the bar's saving mark opens over the picture,
/// which goes on showing under it, and closes by itself once the device saves nothing; while it is open nothing goes to
/// the Mac either, no key among it, and the keys row stays in its place, dimmed. Adding a Mac opens the sheet for
/// adding one (``ScanController``), and a code it takes opens its Mac carrying the code, where the person scanned.
/// Nothing of a code is logged.
@Observable
final class MobileController {
  // Where the window stands. A step is taken on a copy and written back, and an equal value is told to nobody, so one
  // that changes nothing doesn't draw the window.
  private var navigation: MobileNavigation {
    get { standing }
    set { standing = newValue }
  }
  // The choice is written to the preferences only as it changes.
  private var standing: MobileNavigation {
    didSet {
      if standing.choice != oldValue.choice {
        preferences.choice = standing.choice
      }
    }
  }
  // Whether the paired Macs have been read since the window opened, so the rows and the choice are known.
  private var pairedRead = false
  // Whether the Mac a scene made again left is still to open, as the scene went away while the paired Macs were read:
  // it opens as the scene is active again.
  @ObservationIgnored private var leftWaits = false
  // Whether Settings is open, the pages open in it, and a name and icon while they are changed.
  private var settings = MobileSettingsSession()
  // Why the last Forget failed and for which Mac, by its choice id, which the Mac's page says until another page is
  // chosen, a Mac is opened or Forget is asked again.
  private var forgetFailed: (id: String, why: String)?
  private var gesturesOpen = false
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
  // Whether the home's card of the Mac open here is in sight, as the view last said.
  private var cardInSight = false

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
  @ObservationIgnored private let openSettings: @MainActor @Sendable () -> Void
  // The app's version and build, which Settings shows at its foot.
  @ObservationIgnored private let version: (number: String, build: String)
  // Follows keyboards being attached and going, for as long as the window lives.
  @ObservationIgnored private var keyboards: Task<Void, Never>?
  // What the window follows of itself, its stage and its visit, which stops as it goes.
  @ObservationIgnored private var followings: [Following] = []
  // Whether the scene is active, as a look that nobody asked for starts only then, and a still of the visit's
  // picture is made for the home's card only then.
  private var isActive = false
  // Whether the scene is in the background, where the typing row hides what is typed before the system's snapshot.
  private var inBackground = false
  @ObservationIgnored let clock: any Clock<Duration>
  // The date and time now, which when a Mac was last opened and when a visit was left are read against.
  @ObservationIgnored private let now: @MainActor @Sendable () -> Date
  #if DEBUG
    // An ask from outside the window to show a Mac, kept until it is settled: the time since it came, and when in that
    // time the paired Macs were read, where it came before they were.
    @ObservationIgnored var glanceKept: (ask: GlanceAsk, since: @Sendable () -> Duration, listRead: Duration?)?
  #endif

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
    standing = MobileNavigation(preferences.choice)
    playsHaptics = seams.playsHaptics
    openSettings = seams.openSettings
    version = seams.version
    clock = seams.clock
    now = seams.now
    haptics = Haptics(now: seams.clock.elapsed(), player: seams.haptics) { [playsHaptics = seams.playsHaptics] in
      playsHaptics
    }
    scan = ScanController(seams: seams, haptics: haptics)
    recorder = MobileShortcutRecorder(preferences: preferences)
    guard case .success(let thisDevice) = device else {
      stage = nil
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
      openPalette: { owner?.openPalette() },
      onChange: { [store = thisDevice.store] in
        let owner = owner
        // Taken now: a visit that ends during the read is gone from the stage after it.
        let visit = owner?.visit
        // Unstructured: one short read of the paired list, as a visit pairs, ends or forgets a key, after which the
        // choice follows the visit to its Mac's row.
        Task {
          let paired = await store.macs
          owner?.read(paired: paired, visit: visit)
          owner?.visitMoved()
        }
      },
      heardTailnet: { owner?.lookAgain() }
    )
    owner = self
    scan.accepted = { owner?.open($0, of: $1) }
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
      if letIn {
        self?.navigation.wasLetIn()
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
    followings = [covered, row, stripNote, announcement, scanNote, savingGone, wasLetIn, scanVisit, still]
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
        localNetworkOff: search.lastLook?.browse == .refused,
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
      visit: visit?.shown,
      picture: stage?.pane.pictureFacts ?? PictureFacts(),
      overlays: OverlayFacts(
        settings: settings.isOpen
          ? MobileSettingsPresenter.state(
            session: settings,
            facts: MobileSettingsFacts(
              ownName: kind.defaultName,
              look: looks.thisDevice,
              keys: keysChoice,
              pointing: preferences.pointingDefault,
              tracking: preferences.trackingSpeed,
              leftHanded: preferences.padPlaces.leftHanded,
              dragLock: preferences.dragLock,
              saveEnergy: preferences.saveEnergy,
              sentFiles: preferences.sentFiles,
              version: version.number,
              build: version.build,
              here: kind.here,
              menuBar: kind.menuBar
            )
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
      )
    )
  }

  /// The scene's title: the visited Mac's name while a visit is under way, as its menu is named; nil, for the app's
  /// name, otherwise.
  var sceneTitle: String? {
    menu.mac?.items.name
  }

  /// What the menu bar shows: the View menu's items, and the Mac's menu while a visit is under way.
  var menu: MobileMenuState {
    menu(covered: pictureCovered)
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
      keysDown: stage?.pane.input.commandKeysDown ?? []
    )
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
        backToList()
      case .home:
        backToList()
      case .page(let choiceID):
        select(choiceID: choiceID)
      case .open(let choiceID, let scale):
        if let mac = search.directory.listed.first(where: { $0.choiceID == choiceID }), mac.address != nil {
          open(mac, from: .list, at: scale, counting: first)
        } else {
          // A paired Mac whose address another now answers at has no dial: its page says so.
          select(choiceID: choiceID)
        }
      }
      scan.close()
      closeSettings()
      gesturesOpen = false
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
    }
    switch event {
    case .main(.select(.add)):
      addMac()
    case .main(.select(.mac(let id))):
      select(id)
    case .main(.lookAgain):
      lookForMacs(asked: true)
    case .main(.open(let id)):
      open(id)
    case .main(.viewer(.scale(let scale))) where stage != nil:
      // Fit or 100% from any zoom: the stage zooms there, and tells the visit as the window's controls name it.
      stage?.pane.ask(scale)
    case .main(.viewer(.scanAgain)):
      send(.main(.viewer(.leave)))
      scan.open()
    case .main(.viewer(let event)):
      if event == .again, visit?.shown?.ended == true {
        navigation.startsAgain()
      }
      if event == .control || event == .toggleControl {
        uncoverToControl()
      }
      // No look starts by itself as the visit is changed, so the Macs still read as they did before it; only a list of
      // a tailnet's Macs heard during it starts one.
      let wasShown = visit?.shown != nil
      visit?.send(event)
      if wasShown, visit?.shown == nil {
        visitLeft()
      }
    case .main(.edit(.mac(let id), let place)) where place != .inPlace:
      editListed(id, at: place)
    case .main(.editor(let change)):
      keepLook(settings.answer(change))
    case .main:
      break
    case .showVisit:
      showVisit()
    case .cardInSight(let inSight):
      cardInSight = inSight
    case .goBack:
      if navigation.backLeaves(visit?.shown) {
        send(.main(.viewer(.leave)))
      }
      backToList()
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
      preferences.showKeys = preferences.showKeys.toggled(helping: rowHelps)
    case .zoom(let zoomingIn):
      stage?.pane.step(in: zoomingIn)
    case .toggleKeyboard:
      stage?.pane.input.toggleKeyboard()
    case .switchPointing:
      stage?.switchPointing()
    case .skipLesson:
      stage?.pane.input.skipLesson()
    case .openPalette:
      openPalette()
    case .palette(let event):
      answer(event)
    case .keys(.lift(.palette)), .keys(.activate(.palette)):
      openPalette()
    case .showGestures:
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
      scan.open()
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
      addMac(large: true)
    case .scan(.typeName):
      scan.typeName()
    }
  }

  // Adding a Mac, in its sheet: one look begins, after any look under way ends, so a Mac that turned sharing on since
  // the last one is found nearby, and the sheet goes up, at its full height where `large` says so.
  private func addMac(large: Bool = false) {
    lookForMacs(asked: true, afresh: true)
    scan.open(large: large)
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
    navigation.open(search.directory.listed.first { $0.choiceID == choiceID || $0.id == address })
    let dialled = invite.host ?? address
    let began = begins(from: .list) {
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

  // Settings closes, ending what was under way in it, a name being changed kept as it shows.
  private func closeSettings() {
    keepLook(settings.close())
    recorder.stop()
  }

  // What the person did in the form for a shortcut of their own: Save keeps it, a new one at the middle's end; Delete
  // takes it off the row too; both and Cancel go back to Customize Keys.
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
    case .cancel:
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

  // Keeps what the system's sidebar button, or the system itself, made of the list and the page. What the system only
  // says back changes nothing, so the window isn't drawn for it.
  func keepColumns(_ made: MobileColumns) {
    navigation.keep(made, onStage: onStage)
  }

  // A press on the picture while the list of Macs covers it puts the list away, as a click beside a sidebar over a
  // page does, and goes no further.
  private func uncover() {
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
  // and why a Forget failed stays only with its own Mac's page.
  private func select(_ id: String) {
    let listed = search.directory.listed
    let mac = listed.first { $0.id == id }
    if let mac, let shown = visit?.shown, shown.ended, shown.visits(mac) {
      visit?.send(.close)
    }
    if forgetFailed?.id != mac?.choiceID {
      forgetFailed = nil
    }
    sound(navigation.select(mac, over: visit?.shown, in: listed))
  }

  private func showVisit() {
    navigation.showVisit(visit?.shown, in: search.directory.listed)
  }

  private func backToList() {
    sound(navigation.backToList())
  }

  // The visit was left: the window lands, and the Macs are looked for, as no look started by itself during it.
  private func visitLeft() {
    navigation.left()
    lookForMacs(asked: false)
  }

  // Does what a step says becomes of the visit's sound.
  private func sound(_ sound: MobileNavigation.Sound) {
    if sound == .muted {
      visit?.muteSound()
    }
  }

  // A visit is asked for from `place`. Why a Forget failed goes only if a new one began.
  @discardableResult
  private func begins(from place: MobileFront, _ connect: () -> Void) -> Bool {
    let serial = visit?.shown?.serial
    connect()
    guard navigation.begin(visit?.shown, after: serial, from: place) else {
      return false
    }
    forgetFailed = nil
    return true
  }

  // Opens the Mac of that row, which stays chosen.
  private func open(_ id: String) {
    guard let mac = search.directory.listed.first(where: { $0.id == id }) else {
      return
    }
    // The sheet for adding a Mac gives way to the visit, whose page shows the code to compare.
    let place = navigation.opensFrom(sheetIsUp: scan.isUp)
    scan.close()
    open(mac, from: place)
  }

  // Opens a listed Mac: its row chosen, its page in front, whatever stood aside put away, and its dial begun, at
  // `scale` once its picture draws where one is given. Leaving the visit lands at `place`.
  private func open(
    _ mac: ListedMac,
    from place: MobileFront,
    at scale: ViewerScale? = nil,
    counting first: FirstPicture = FirstPicture()
  ) {
    guard let address = mac.address else {
      return
    }
    navigation.open(mac)
    let dial = search.directory.opening(address)
    begins(from: place) {
      stage?.open(address, called: dial.name, expecting: dial.expecting, at: scale, counting: first)
    }
  }

  // Pairs with the Mac at the name or address typed, or opens it with no code when it is a paired Mac's stored
  // address.
  private func pairTyped() {
    guard let address = TypedAddress.address(typed) else {
      return
    }
    let directory = search.directory
    let dial = directory.opening(address)
    let choiceID = ListedMac.choiceID(key: dial.expecting, address: address)
    navigation.open(directory.listed.first { $0.choiceID == choiceID || $0.id == address })
    scan.close()
    begins(from: .list) {
      visit?.connect(to: address, called: dial.name, expecting: dial.expecting, typed: true)
    }
  }

  private func visitMoved() {
    navigation.visitMoved(to: visit?.shown, in: search.directory.listed)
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
        forgot(mac, id: id)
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
      visitLeft()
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
    sound(navigation.forgot(id, over: visit?.shown, in: search.directory.listed))
  }

  // The paired Macs as kept now, then the look, only if the scene is still active once the list is read. One under way
  // isn't started again, but one asked `afresh` runs once more after it ends. One that nobody asked for starts only if
  // no visit has the stage.
  private func lookForMacs(asked: Bool, afresh: Bool = false) {
    guard case .success(let device) = device else {
      return
    }
    // Unstructured: one short read of the paired list before the look, which runs on its own.
    Task {
      let visit = visit
      let paired = await device.store.macs
      read(paired: paired, visit: visit)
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
      guard asked || visit?.shown?.ended != false else {
        return
      }
      if afresh {
        search.lookAgain(as: device.identity)
      } else {
        search.look(as: device.identity)
      }
    }
  }

  // A list of a paired Mac's tailnet's Macs came during a visit, in place of the one it gave before: what the old one
  // alone named goes at once, also from the look under way, and the new one is looked for at once, so its Macs show
  // while the visit goes on.
  private func lookAgain() {
    search.keepOnTailnet(preferences.tailnets.macs(at: now()))
    guard case .success(let device) = device else {
      return
    }
    search.lookAgain(as: device.identity)
  }

  // Takes in a read of the paired list: the directory and the names chosen, the Mac the visit got into, the one from
  // before the read, which may have ended during it, else one begun since, then the tailnets' lists kept.
  private func read(paired: [PairedMac], visit before: Visit?) {
    if let looks = search.read(paired: paired, looks: preferences.macLooks) {
      preferences.macLooks = looks
    }
    if let visit = before ?? visit {
      search.reached(by: visit)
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

  // The visit whose picture has the window now, by its serial, if one does.
  private var onStage: Int? {
    navigation.onStage(visit?.shown, in: search.directory.listed, hasPaired: !search.directory.paired.isEmpty)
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
      here: kind.here
    )
  }

  // Whether the list of Macs, a page chosen in its place, Settings, Help › Gestures or the sheet for adding a Mac is
  // over a visit's picture, so nothing goes to the Mac meanwhile and the keys row goes.
  private var pictureCovered: Bool {
    pictureCovered(in: search.directory.listed)
  }

  // ``pictureCovered``, from the Macs listed as the draw read them, with the command palette or as if it weren't up.
  func pictureCovered(in listed: [ListedMac], palette counts: Bool = true) -> Bool {
    navigation.covers(visit?.shown, in: listed, hasPaired: !search.directory.paired.isEmpty)
      || settings.isOpen || gesturesOpen || scan.isUp || (counts && palette.holds)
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
