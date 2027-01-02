#if DEBUG
  import SwiftUI

  /// One of the window's samples on iOS as it stands while it is tried on a device (``MobileGallery``): the sample's
  /// state, and what the few things the gallery answers bring in, each made for the device it is drawn for. What an
  /// event makes of the sample is decided here, with no view around it; whatever it doesn't name goes nowhere.
  struct MobileSample {
    /// The sample as it stands now.
    private(set) var state: MobileMainState
    // The device it is drawn for.
    private let device: SampleDevice
    // The shape the sample's picture takes at Fit.
    private var fitShape: CGSize?
    // What the gear shows: the sample's own Settings, or the usual one when the sample has none.
    private let settings: MobileSettingsState
    // The sample's keys row, which Show Keys brings back.
    private let keys: KeyRowState?
    // What the saving mark opens: the sample's own card, or the usual one for its mark.
    private let savingCard: SavingCardState
    // The editor of a Mac's name and icon, as the sample's row and page open it.
    private let rowEditor: MacEditorState?
    // Whether its connecting fails a moment after it shows, as by the name ``PreviewStates/connectFails``.
    private let connectingFails: Bool
    // Whether a Mac opened in it shows its picture a moment later, as by the name ``PreviewStates/connectArrives``.
    private let connectingArrives: Bool
    // The shape asked for, which a picture that comes later takes too.
    private let shape: CGSize?
    // Whether the Mac being opened is to be controlled from its first picture.
    private var opensControlling = false
    // The palette the sample opened with, which opening it again brings back; nil for the usual one.
    private let palette: PaletteState?

    /// Finds the sample by its name; nil when no sample has it.
    ///
    /// - Parameters:
    ///   - name: The sample's name, one of ``PreviewStates/mobileMains``'s.
    ///   - device: The device to make it for.
    ///   - shape: The size of a Mac's screen whose shape the sample's picture takes at Fit; nil for the sample's own.
    ///   - typing: Whether Echo's keyboard is up over it, which the keys row's Keyboard key then puts away.
    init?(name: String, device: SampleDevice, shape: CGSize?, typing: Bool) {
      let found = device.samples {
        PreviewStates.mobileMains.first { $0.name == name }?
          .state
      }
      guard var sample = found else {
        return nil
      }
      if let shape, sample.picture?.shape != nil {
        sample.picture?.shape = shape
      }
      if typing, let row = sample.keys {
        sample.keys = PreviewStates.keyRowTyping(row)
      }
      self.device = device
      state = sample
      fitShape = sample.picture?.shape
      keys = sample.keys
      settings = sample.settings ?? device.samples { PreviewStates.mobileSettings }
      savingCard = device.samples { PreviewStates.savingCard(for: sample.bar?.saving) }
      rowEditor = device.samples { PreviewStates.mobileRowEditing.home.editor }
      connectingFails = name == PreviewStates.connectFails
      connectingArrives = name == PreviewStates.connectArrives
      self.shape = shape
      palette = sample.palette
    }

    /// Whether the sample connects now and fails in a moment (``connectingFailed()``).
    var failsSoon: Bool {
      guard connectingFails, case .connecting = state.stage else {
        return false
      }
      return true
    }

    /// Whether the sample connects now and shows its picture in a moment (``arrives()``).
    var arrivesSoon: Bool {
      guard connectingArrives, case .connecting = state.stage else {
        return false
      }
      return true
    }

    /// The Mac being opened shows its first picture, watched or controlled as it was opened.
    mutating func arrives() {
      guard arrivesSoon else {
        return
      }
      let controls = opensControlling
      state = device.samples {
        controls ? PreviewStates.mobileKeys(PreviewStates.keyRow) : PreviewStates.mobileWatching
      }
      if let shape {
        state.picture?.shape = shape
        state.picture?.trackpadRoom = true
      }
      fitShape = state.picture?.shape
      state.front = .page
    }

    /// The sample's connecting fails, as a Mac that doesn't answer: the page says so in connecting's place, under the
    /// same bar, with Try Again, which connects again.
    mutating func connectingFailed() {
      guard failsSoon, let name = state.bar?.name else {
        return
      }
      let (page, close) = PreviewStates.cantReach(name, device: MacIcon.laptop.symbol).asPage
      state.stage = .message(page)
      state.bar?.close = close
      state.bar?.status = "Can’t reach"
      state.bar?.dot = .resting
      state.bar?.leave = nil
    }

    /// Whether the sample's visit controls the Mac, which the stand-in for its picture then shows.
    var controlling: Bool {
      state.picture?.chrome.mode == .controlling
    }

    /// Whether the trackpad stands under the sample's picture, where the stand-in's card casts no shadow.
    var padUnder: Bool {
      state.picture?.trackpadRoom == true
    }

    /// Whether the sample's picture fills the glass.
    var fills: Bool {
      state.fullScreen != nil
    }

    /// The sample as the window draws it at a live stage's scale, so a change of scale moves the card in the same
    /// update and with its animation: at 100% the picture has all the room above the keys row. Its trackpad shows the
    /// live stage's lesson where it has one.
    ///
    /// - Parameters:
    ///   - scale: The live stage's scale, which the bar's Fit and 100% show as the product's does.
    ///   - between: Whether the live stage's zoom is neither Fit nor 100%, so the bar shows neither chosen.
    ///   - shownHeight: How tall the live stage shows its picture while zoomed past Fit; nil at Fit.
    ///   - zoomedPad: How far past Fit the live stage zooms while its trackpad stays under the picture; nil otherwise.
    ///   - zoomMoves: Whether a zoom past Fit moves the live stage's picture now, by fingers or as it settles.
    ///   - pad: What the live stage's trackpad shows: whether its room is one, its lesson, its places and its words;
    ///     nil for the sample's own.
    ///   - lift: How far the live stage's card rises at Fit, clear of a keyboard; nil for the sample's own.
    ///   - editors: Customize Keys as the keys stand now, on the row and at full screen's sides; none for the sample's
    ///     own.
    /// - Returns: The state to draw.
    func drawn(
      at scale: ViewerScale,
      between: Bool = false,
      shownHeight: CGFloat? = nil,
      zoomedPad: ZoomedPad? = nil,
      zoomMoves: Bool = false,
      pad: (room: Bool, lesson: TrackpadLessonState?, places: PadPlacesState, note: String?)? = nil,
      lift: CGFloat? = nil,
      editors: [KeysPlace: KeyRowEditorState] = [:]
    ) -> MobileMainState {
      var scaled = state
      if let row = editors[.row], let sides = editors[.sides] {
        scaled.settings?.keyboard.editor = row
        scaled.settings?.fullScreen.editor = sides
      }
      if let lift {
        scaled.picture?.lift = lift
      }
      scaled.picture?.chrome.scale = scale
      scaled.bar?.controls?.scale = scale
      scaled.bar?.controls?.between = between
      scaled.picture?.shownHeight = scale == .fit ? nil : shownHeight
      scaled.picture?.zoomedPad = scale == .fit ? nil : zoomedPad
      scaled.picture?.zoomMoves = zoomMoves
      if let pad {
        scaled.picture?.trackpadRoom = pad.room
        scaled.picture?.lesson = pad.room ? pad.lesson : nil
        scaled.picture?.padPlaces = pad.places
        scaled.picture?.padNote = pad.note
      }
      scaled.picture?.shape = scale == .fit ? fitShape : nil
      return scaled
    }

    /// Does what the person asks, where the sample answers it.
    ///
    /// - Parameter event: What they did.
    mutating func answer(_ event: MobileEvent) {
      switch event {
      case .main(let event) where event != .toggleFullScreen:
        answer(event)
      case .openControlling:
        opens()
        opensControlling = true
      case .openWatching:
        opens()
      case .takeOnPad:
        answer(.viewer(.control))
      case .showVisit:
        state.front = .page
        state.columns = .page
      case .goBack:
        state.front = .list
      case .columns(let columns):
        state.columns = columns
      case .openSettings:
        state.settings = settings
      case .deviceName:
        let editing = device.samples { PreviewStates.mobileSettingsDeviceEditing }
        state.settings = state.settings ?? settings
        state.settings?.device = editing.device
        state.settings?.closesOnEscape = false
      case .closeSettings:
        state.settings = nil
      case .settingsPath(let path):
        state.settings?.path = path
      case .settings(.editor(.name(let name))) where state.settings?.device.isEditing == true:
        state.settings?.device.name = name
      case .settings(.editor(.save)), .settings(.editor(.cancel)):
        state.home.editor = nil
        state.settings?.device.isEditing = false
        state.settings?.closesOnEscape = true
      case .keys(let event):
        answer(event)
      case .toggleKeys:
        state.keys = state.keys == nil ? keys : nil
        let title = state.keys == nil ? PreviewStates.showKeys : PreviewStates.hideKeys
        let sends = state.picture?.chrome.mode == .controlling
        state.windowItems = device.samples { PreviewStates.windowItems(keys: title, sends: sends) }
      case .main(.toggleFullScreen):
        state.fullScreen = state.fullScreen == nil ? PreviewStates.fullScreenFirst : nil
      case .fullScreen(.understood), .fullScreen(.rested):
        state.fullScreen?.leading?.isOut = false
        state.fullScreen?.trailing?.isOut = false
        state.fullScreen?.note = nil
      case .fullScreen(.talk(let place)):
        state.fullScreen?.talk?.place = place
      case .fullScreen(.brought):
        state.fullScreen?.leading?.isOut = true
        state.fullScreen?.trailing?.isOut = true
      case .closeGestures:
        state.gestures = nil
      case .scan(.open):
        state.scan = device.samples { PreviewStates.scanSheet }
      case .scan(.cancel):
        state.scan = nil
      case .scan(.otherWays):
        state.scan = device.samples { PreviewStates.scanSheetOtherWays }
      case .scan(.typeName):
        state.scan = state.scan ?? device.samples { PreviewStates.scanSheetOtherWays }
        state.scan?.nameAsks += 1
        state.scan?.title = PreviewStates.scanSheetDenied.title
      case .skipLesson:
        state.picture?.lesson = nil
      case .showLesson:
        state.gestures = nil
        state.settings = nil
      case .openSaving:
        state.savingCard = savingCard
      case .closeSaving:
        state.savingCard = nil
      case .saveEnergy(let on), .settings(.picture(.saveEnergy(let on))):
        state.savingCard?.saveEnergy?.isOn = on
        state.settings?.saveEnergy.isOn = on
      case .openPalette:
        openPalette()
      case .palette(let event):
        answer(event)
      default:
        break
      }
    }

    // What the views the window shares with the Mac's send: a row chosen or opened, an editor, Watch and Control.
    private mutating func answer(_ event: MainEvent) {
      switch event {
      case .select:
        state.front = .page
      case .open, .viewer(.again):
        opens()
      case .edit(let target, .onRow):
        state.home.editor = rowEditor
        state.home.editor?.target = target
      case .edit(_, .onPage):
        var editor = rowEditor
        editor?.place = .onPage
        pageEditor(editor)
      case .editor(.save), .editor(.cancel):
        pageEditor(nil)
      case .viewer(.control):
        // Control taken by touch shows the keys row, as a visit's does with Show Keys at When I touch.
        switchMode { PreviewStates.mobileKeys(PreviewStates.keyRow) }
      case .viewer(.watch):
        switchMode { PreviewStates.mobileWatching }
      default:
        break
      }
    }

    // Each press of the microphone takes a talk one step on: getting ready, listening, then words.
    private static func talk(after talk: TalkState?) -> TalkState {
      switch talk {
      case nil: PreviewStates.talkReady
      case PreviewStates.talkReady: PreviewStates.talkListening
      default: PreviewStates.talkWords
      }
    }

    // More swaps the shortcut keys in or out, All Keys opens the list of every key and Close closes it, the paste tip's
    // button takes the tip away, Actions opens the palette, the microphone begins a talk, a talk's keys end it, and a
    // tap on one of its words brings the strip to fix it.
    private mutating func answer(_ event: KeyRowEvent) {
      switch event {
      case .press(.more):
        guard var row = state.keys else {
          return
        }
        row.swapped.toggle()
        if let more = row.caps.firstIndex(where: { $0.key == .more }) {
          row.caps[more].isOn = row.swapped
          row.caps[more].value = row.swapped ? "Shown" : "Hidden"
        }
        state.keys = row
      case .lift(.windows), .activate(.windows):
        answer(WindowCardEvent.toggle)
      case .press(.allKeys):
        state.keys?.allKeys = PreviewStates.allKeys
      case .closeAllKeys:
        state.keys?.allKeys = nil
      case .closeTip, .openSystemSettings, .pasteMacCopy:
        state.keys?.tip = nil
      case .press(.talk), .activate(.talk):
        let next = Self.talk(after: state.keys?.talk)
        state.keys?.talk = next
        // The talk's card stands alone while they talk.
        state.fullScreen?.leading?.isOut = false
        state.fullScreen?.trailing?.isOut = false
        state.fullScreen?.handle = nil
        if state.fullScreen?.talk == nil {
          state.fullScreen?.talk = PreviewStates.fullScreenTalk
        }
      case .endTalk:
        state.keys?.talk = nil
        state.fullScreen?.leading?.isOut = true
        state.fullScreen?.trailing?.isOut = true
        state.fullScreen?.talk = nil
        state.fullScreen?.handle = PreviewStates.fullScreenFirst.handle
      case .fixWord:
        state.keys?.talk = nil
        state.strip = PreviewStates.stripFixing
      case .lift(.palette), .activate(.palette):
        openPalette()
      case .windows(let event):
        answer(event)
      default:
        break
      }
    }

    // The card of the Mac's windows opened or closed, and what its menu chooses.
    private mutating func answer(_ event: WindowCardEvent) {
      switch event {
      case .toggle:
        let opens = state.keys?.windows == nil
        state.keys?.windows = opens ? PreviewStates.windowCard : nil
      case .close, .open, .display:
        state.keys?.windows = nil
      case .look(let look):
        state.keys?.windows?.look = look
      case .zooms(let zooms):
        state.keys?.windows?.zooms = zooms
      case .sees, .loses:
        break
      }
      let isOpen = state.keys?.windows != nil
      state.windowItems?.windows?.isOpen = isOpen
      if let key = state.keys?.caps.firstIndex(where: { $0.key == .windows }) {
        state.keys?.caps[key].isOn = isOpen
      }
    }

    // The palette opened, its field taking the keys, or closed where it is open, as ⌘K closes it: the sample's own,
    // with a hardware keyboard's hints where it has them, or the usual one, with none, as with no hardware keyboard.
    private mutating func openPalette() {
      var opened = palette ?? device.samples { PreviewStates.palette }
      if palette == nil {
        opened.hints = []
      }
      opened.typing = true
      opened.softKeyboard = opened.hints.isEmpty
      state.palette = state.palette == nil ? opened : nil
    }

    // The palette's field taking the keys or giving them up, and what is typed, which narrows nothing; a row run, Esc
    // and a tap outside close it.
    private mutating func answer(_ event: PaletteEvent) {
      switch event {
      case .query(let query):
        state.palette?.query = query
      case .typing(let typing):
        state.palette?.typing = typing
      case .run, .runChosen, .escape, .close:
        state.palette = nil
      case .step, .wantsIcon, .appeared, .dismissed:
        break
      }
    }

    /// The Mac's icon for a row of the palette came: every row of that name for its app shows it, and the next one
    /// still without is asked for.
    ///
    /// - Parameters:
    ///   - icon: The icon.
    ///   - thing: What the row names.
    mutating func show(_ icon: CGImage?, for thing: MacThing) {
      guard var palette = state.palette else {
        return
      }
      for section in palette.sections.indices {
        if let row = palette.sections[section].rows.firstIndex(where: { $0.action == .mac(thing) }) {
          palette.sections[section].rows[row].icon = icon
        }
      }
      palette.awaitsIcon = PreviewStates.awaitsIcon(palette)
      state.palette = palette
    }

    /// The icon of the app a window on the card is of came.
    ///
    /// - Parameters:
    ///   - icon: The icon.
    ///   - window: The window's id.
    mutating func show(_ icon: CGImage?, of window: UInt32) {
      guard let place = state.keys?.windows?.windows.firstIndex(where: { $0.id == window }) else {
        return
      }
      state.keys?.windows?.windows[place].icon = icon
    }

    // Watch or Control chosen on a sample showing a picture: its bar, picture and keys row become the other's, as a
    // visit's do, so the switch can be watched.
    private mutating func switchMode(to other: () -> MobileMainState) {
      let made = device.samples(other)
      guard state.picture != nil, let picture = made.picture else {
        return
      }
      state.bar = made.bar
      state.picture?.chrome = picture.chrome
      state.picture?.showsControlNote = picture.showsControlNote
      state.picture?.trackpadRoom = picture.trackpadRoom
      state.picture?.watching = picture.watching
      state.picture?.rowCards = picture.rowCards
      state.keys = made.keys
    }

    // A Mac opened from its row or its page: the page that connects to it comes in front, under the visit's bar.
    private mutating func opens() {
      let connecting = device.samples { PreviewStates.mobileConnecting(PreviewStates.connecting) }
      opensControlling = false
      state.stage = connecting.stage
      state.bar = connecting.bar
      state.front = .page
    }

    // The sample's Mac page with the editor on it for its Mac, or with none.
    private mutating func pageEditor(_ editor: MacEditorState?) {
      guard case .mac(var shown) = state.stage else {
        return
      }
      shown.page.editor = editor
      shown.page.editor?.target = .mac(shown.page.id)
      state.stage = .mac(shown)
    }
  }
#endif
