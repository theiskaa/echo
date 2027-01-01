import EchoFront
import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// Whole window and picture values for visits where the sheets, the lesson, saving and control overlap.
extension MobilePresenterTests {
  // A display's shape at Fit.
  private var shape: CGSize {
    CGSize(width: Int(display.pixelWidth), height: Int(display.pixelHeight))
  }

  // A zoom past Fit with the trackpad kept under the picture.
  private var pad: ZoomedPad {
    ZoomedPad(display: CGSize(width: 1512, height: 982), zoom: 2)
  }

  // The keys row as the stage shows it.
  private var row: KeyRowState {
    KeyRowCapPresenter.state(KeyRowDisplay(), isEnabled: true)
  }

  // A strip of text waiting over the row.
  private var strip: TypingStripState {
    TypingStripState(waiting: "hello", composing: "", note: nil, send: "Send", sendAndReturn: "Send ⏎", canSend: true)
  }

  // The window's items in the bar's View menu.
  private var items: WindowItemsState {
    WindowItemsState(keysMenu: "Keys", keys: "Hide Keys", customize: "Customize Keys…")
  }

  // Settings as open over the window.
  private var settings: MobileSettingsState {
    MobileSettingsPresenter.state(
      session: MobileSettingsSession(),
      facts: MobileSettingsFacts(
        ownName: "iPad",
        look: MacLook(),
        keys: MobileKeysChoice(),
        pointing: .touch,
        tracking: .standard,
        leftHanded: false,
        dragLock: false,
        saveEnergy: true,
        startsInControl: false,
        sentFiles: .place,
        version: "1.0",
        here: .iPad,
        menuBar: false
      )
    )
  }

  // The window drawn with every input given, as the controller gives them.
  private func whole(
    _ visit: VisitShown,
    chosen: Chosen?,
    aside: Int? = nil,
    scan: ScanFacts = ScanFacts(),
    settings: MobileSettingsState? = nil,
    lines: StageLines,
    last: LastInput?,
    gestures: GestureListState? = nil,
    savingOpen: Bool = false,
    trackpadRoom: Bool = false,
    settled: ViewerChromeState? = nil,
    lesson: PadGesture? = nil,
    padLocked: Bool = false,
    zoomMoves: Bool = false
  ) -> MobileMainState {
    MobilePresenter.state(
      directory: DirectoryFacts(macs: [studio], paired: [], pages: PageFacts(here: .iPad), looks: MacLooks()),
      selection: SelectionFacts(chosen: chosen, aside: aside, scan: scan, front: .page),
      visit: visit,
      picture: PictureFacts(
        shape: shape,
        lines: lines,
        lift: 24,
        footCover: 40,
        last: last,
        trackpadRoom: trackpadRoom,
        settled: settled,
        lesson: lesson,
        padLocked: padLocked,
        shownHeight: 300,
        zoomedPad: pad,
        zoomMoves: zoomMoves
      ),
      overlays: OverlayFacts(
        settings: settings,
        gestures: gestures,
        savingOpen: savingOpen,
        keys: row,
        strip: strip,
        windowItems: items
      ),
      preferences: PreferenceFacts(
        ownName: DeviceKind.iPad.defaultName,
        padPlaces: PadPlacesState(leftHanded: true, cornerUsed: true)
      )
    )
  }

  @Test("watching with keys used, the switch line due, saving open and Help open, the window and picture are whole")
  func wholeWatching() throws {
    let lowPower = SavingShown(reason: .lowPowerMode, cap: .thirty, sleepsSooner: false, saveEnergy: true)
    let visit = visit(.connected(watching), keys: "⌘ /", saving: lowPower)
    let gestures = GestureListPresenter.state(KeyboardChoice(), here: .iPad)
    let lines = StageLines(noteShown: true, switchLine: .appSwitcher, plays: 2)
    let shown = whole(
      visit,
      chosen: chosen,
      lines: lines,
      last: .keyOrClick,
      gestures: gestures,
      savingOpen: true,
      zoomMoves: true
    )
    var picture = MobilePictureState(
      shape: shape,
      chrome: visit.chrome,
      hint: ControlHintState(keys: "⌥ ⇥", words: MobileWords.switchesApps("Studio"), visit: 1, plays: 2),
      lift: 24,
      footCover: 40
    )
    picture.padPlaces = PadPlacesState(leftHanded: true, cornerUsed: true)
    picture.rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
    picture.zoomMoves = true
    picture.watching = WatchingBarState(
      note: MobileWords.touchesStay,
      padTitle: MobileWords.yourTrackpad,
      padLine: MobileWords.takeToUse,
      take: MenuBarWords.takeControl,
      keys: "⌘ /",
      cards: KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false),
      actions: "Actions"
    )
    #expect(shown.picture == picture)
    #expect(shown.bar == (try #require(visit.page).0))
    #expect(shown.selected == .mac(studio.id))
    #expect(shown.stage == .picture)
    #expect(shown.isOnStage)
    #expect(shown.front == .page)
    #expect(shown.columns == .page)
    #expect(shown.settings == nil)
    #expect(shown.keys == row)
    #expect(shown.strip == strip)
    var items = items
    items.paletteInMenu = false
    #expect(shown.windowItems == items)
    #expect(shown.gestures == gestures)
    #expect(shown.savingCard == visit.chrome.savingCard)
    #expect(shown.savingCard != nil)
    #expect(shown.scan == nil)
  }

  @Test("practising on a zoomed trackpad with the drag locked under Settings, the window and picture are whole")
  func wholePractising() throws {
    let visit = visit(.connected(watching), scale: .actual, mode: .controlling)
    let settings = settings
    let shown = whole(
      visit,
      chosen: chosen,
      settings: settings,
      lines: StageLines(noteShown: true),
      last: .touch,
      savingOpen: true,
      trackpadRoom: true,
      lesson: .scroll,
      padLocked: true
    )
    var chrome = visit.chrome
    chrome.controlNote = ControlNote(lead: MobileWords.lessonNote("Studio"), keys: nil, tail: nil)
    var picture = MobilePictureState(shape: nil, chrome: chrome, showsControlNote: true, lift: 24, footCover: 40)
    picture.trackpadRoom = true
    picture.lesson = TrackpadLessonPresenter.state(.scroll, mac: "Studio")
    picture.padPlaces = PadPlacesState(leftHanded: true, cornerUsed: true)
    picture.rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
    picture.padNote = "Dragging · Tap to drop"
    picture.shownHeight = 300
    picture.zoomedPad = pad
    #expect(shown.picture == picture)
    #expect(shown.stage == .picture)
    #expect(shown.isOnStage)
    #expect(shown.settings == settings)
    #expect(shown.keys == row)
    #expect(shown.strip == strip)
    #expect(shown.savingCard == nil)
    #expect(try #require(shown.bar).saving == nil)
  }

  @Test("stepped aside to the page for adding a Mac under the scan sheet, the picture is whole and the row goes")
  func wholeSteppedAside() throws {
    let visit = visit(.connected(watching), keys: "⌘ /")
    let up = ScanFacts(camera: .allowed, isUp: true, showsCamera: true)
    let shown = whole(
      visit,
      chosen: .add,
      aside: visit.serial,
      scan: up,
      lines: StageLines(gestureTip: true),
      last: nil
    )
    var chrome = visit.chrome
    chrome.controlNote = ControlNote(lead: MobileWords.gestureTip, keys: nil, tail: nil)
    var picture = MobilePictureState(shape: shape, chrome: chrome, showsControlNote: true, lift: 24, footCover: 40)
    picture.padPlaces = PadPlacesState(leftHanded: true, cornerUsed: true)
    picture.rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
    picture.watching = WatchingBarState(
      note: MobileWords.touchesStay,
      padTitle: MobileWords.yourTrackpad,
      padLine: MobileWords.takeToUse,
      take: MenuBarWords.takeControl,
      cards: KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false),
      actions: "Actions"
    )
    #expect(shown.picture == picture)
    let page = try #require(addPage(shown.stage))
    #expect(shown.selected == .add)
    #expect(shown.bar == nil)
    #expect(!shown.isOnStage)
    #expect(shown.columns == .both)
    #expect(shown.keys == nil)
    #expect(shown.strip == nil)
    #expect(shown.windowItems == items)
    #expect(try #require(shown.scan).page == page)
  }

  @Test("through a reconnect the watching bar keeps the settled chrome's keys, Take Control faded, the picture whole")
  func wholeReconnecting() throws {
    let settled = visit(.connected(watching), keys: "⌘ /").chrome
    let visit = visit(.reconnecting(watching), keys: "")
    let shown = whole(visit, chosen: chosen, lines: StageLines(), last: .keyOrClick, settled: settled)
    var picture = MobilePictureState(shape: shape, chrome: visit.chrome, lift: 24, footCover: 40)
    picture.padPlaces = PadPlacesState(leftHanded: true, cornerUsed: true)
    picture.rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
    picture.watching = WatchingBarState(
      note: MobileWords.touchesStay,
      padTitle: MobileWords.yourTrackpad,
      padLine: MobileWords.takeToUse,
      take: MenuBarWords.takeControl,
      keys: "⌘ /",
      cards: KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false),
      actions: "Actions",
      reconnecting: true
    )
    #expect(shown.picture == picture)
    #expect(shown.stage == .picture)
    #expect(shown.keys == row)
  }

  @Test("a message in the picture's place takes the row and strip away, and the picture is whole")
  func wholeMessage() throws {
    var locked = watching
    locked.locked = true
    let visit = visit(.connected(locked), onStage: true, mode: .controlling)
    let shown = whole(visit, chosen: chosen, lines: StageLines(noteShown: true), last: .keyOrClick)
    var picture = MobilePictureState(shape: shape, chrome: visit.chrome, lift: 24, footCover: 40)
    picture.padPlaces = PadPlacesState(leftHanded: true, cornerUsed: true)
    picture.rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
    #expect(shown.picture == picture)
    #expect(shown.stage != .picture)
    #expect(shown.isOnStage)
    #expect(shown.keys == nil)
    #expect(shown.strip == nil)
  }
}
