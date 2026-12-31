import EchoFront
import EchoLink
import EchoUI
import Foundation
import Observation

/// Settings on iOS: the pages open in it, the names and icons and the shortcut being changed there, the recorder for
/// the control shortcut, and each choice made on its pages, kept in the preferences. A name being changed is kept as
/// it shows whenever its field goes out of sight.
@Observable
final class MobileSettingsController {
  /// Settings' recorder for the control shortcut.
  let recorder: MobileShortcutRecorder
  private var session = MobileSettingsSession()
  // The languages the Keyboard page offers to talk in.
  @ObservationIgnored private let languages: TalkLanguageList
  @ObservationIgnored private let preferences: MobilePreferences
  @ObservationIgnored private let kind: DeviceKind
  @ObservationIgnored private let playsHaptics: Bool
  @ObservationIgnored private let version: String

  /// Creates it, closed.
  ///
  /// - Parameters:
  ///   - preferences: Where the choices are kept.
  ///   - kind: The kind of device it is on.
  ///   - playsHaptics: Whether the device plays haptics.
  ///   - version: The app's version, shown at its foot.
  ///   - listening: How the person is heard, which says the languages.
  init(
    preferences: MobilePreferences,
    kind: DeviceKind,
    playsHaptics: Bool,
    version: String,
    listening: Listening
  ) {
    self.preferences = preferences
    self.kind = kind
    self.playsHaptics = playsHaptics
    self.version = version
    recorder = MobileShortcutRecorder(preferences: preferences)
    languages = TalkLanguageList(listening)
  }

  /// Whether Settings is open.
  var isOpen: Bool {
    session.isOpen
  }

  /// This device's name, or a Mac's name and icon, while they are changed, in Settings or on the window.
  var editing: MacEdit? {
    session.editing
  }

  /// Opens Settings on its first page, and reads the languages its Keyboard page offers before the person is there.
  func open() {
    keep(session.open())
    languages.read()
  }

  /// Closes Settings, ending what was under way in it, a name being changed kept as it shows.
  func close() {
    keep(session.close())
    recorder.stop()
  }

  /// The pages open now. Leaving the control shortcut's page lets go of a shortcut being recorded there, so the keys
  /// typed after are the page's in front; and a page opening over the first keeps this device's name as it shows, as
  /// its field is out of sight.
  ///
  /// - Parameter path: The pages open over the first.
  func show(_ path: [MobileSettingsPage]) {
    if !path.isEmpty {
      keepDeviceName()
    }
    session.show(path)
    if !session.showsControlShortcut {
      recorder.stop()
    }
  }

  /// Starts changing this device's name where it stands on Settings' first page, opening Settings there first if it
  /// was closed or on another page. The draft begins as the name shown, the device's own where the person chose none,
  /// so the field keeps its words as it takes the keyboard; left as the device's own, or empty, it is no name of the
  /// person's. Asked again while the name is changed, it leaves what was typed.
  func editDevice() {
    guard !session.namesThisDevice else {
      return
    }
    if !session.isOpen {
      open()
    }
    show([])
    let shown = MacLook(name: preferences.shownName)
    keep(session.edit(MacEdit(.thisDevice, place: .onRow, own: kind.defaultName, look: shown)))
  }

  /// Starts changing a paired Mac's name and icon, keeping any other change still open.
  ///
  /// - Parameters:
  ///   - mac: The Mac as listed; nil, for one no longer paired, only keeps the change still open.
  ///   - place: Where the editor stands.
  func edit(_ mac: ListedMac?, at place: EditPlace) {
    guard let mac, mac.pairedKey != nil else {
      keep(session.answer(.save))
      return
    }
    keep(session.edit(.renaming(mac, at: place, looks: preferences.macLooks)))
  }

  /// Takes in what the person did in the editor of a name and icon.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: MacEditorEvent) {
    keep(session.answer(event))
  }

  /// Keeps this device's name as it shows, if it is being changed, as its field goes out of sight.
  func keepDeviceName() {
    keep(session.keepDeviceName())
  }

  /// A paired Mac was forgotten: a change to its name goes with it.
  ///
  /// - Parameter id: The Mac's ``ListedMac/choiceID``.
  func forgot(_ id: String) {
    session.forgot(id)
  }

  /// The paired Macs were read again. Paired again with a new key, a Mac is another one here, so nothing shows a change
  /// of the old one's name any more.
  ///
  /// - Parameter paired: The paired Macs.
  func read(_ paired: [PairedMac]) {
    if case .other(let id) = session.editing?.mac, paired.mac(choiceID: id) == nil {
      session.forgot(id)
    }
  }

  /// Opens the form for a new shortcut of the person's own.
  ///
  /// - Parameter place: Where the keys it joins stand.
  func newShortcut(at place: KeysPlace) {
    session.openShortcut(ShortcutDraft(new: UUID().uuidString), at: place)
  }

  /// Opens the form for one of the person's own shortcuts, while it is still kept.
  ///
  /// - Parameters:
  ///   - id: Its id.
  ///   - place: Where the keys it is among stand.
  func editShortcut(_ id: String, at place: KeysPlace) {
    if let shortcut = preferences.keyRow.shortcut(id) {
      session.openShortcut(ShortcutDraft(editing: shortcut), at: place)
    }
  }

  /// What the person did in the form for a shortcut of their own: Save keeps it, a new one at the end of the keys of
  /// the page it was opened from; Delete takes it off the row and full screen's sides too; both go back to Customize
  /// Keys.
  ///
  /// - Parameter event: What they did.
  func answer(_ event: ShortcutEditorEvent) {
    guard let draft = session.shortcut else {
      return
    }
    switch event {
    case .save:
      guard let shortcut = draft.shortcut else {
        return
      }
      preferences.keyRow = KeyRowEditing.save(shortcut, in: preferences.keyRow, at: session.keysPlace)
      session.closeShortcut()
    case .delete:
      preferences.keyRow = KeyRowEditing.delete(draft.id, in: preferences.keyRow)
      session.closeShortcut()
    case .name, .modifier, .key:
      session.change(ShortcutEditorPresenter.answer(event, to: draft))
    }
  }

  /// Arranges the keys, as on Customize Keys.
  ///
  /// - Parameters:
  ///   - event: What moves, comes or goes.
  ///   - place: Where the keys stand.
  func arrange(_ event: KeyRowEditorEvent, at place: KeysPlace) {
    preferences.keyRow = KeyRowEditing.apply(event, to: preferences.keyRow, at: place)
  }

  /// Keeps a choice made on a page of Settings, or on a page of the window that has the same one.
  ///
  /// - Parameter event: The choice; any other event changes nothing.
  func choose(_ event: MobileEvent) {
    switch event {
    case .name(let text):
      preferences.name = MacName.typed(text)
    case .settings(.recordShortcut):
      recorder.toggle()
    case .settings(.resetShortcut):
      recorder.reset()
    case .settings(.picture(.saveEnergy(let on))), .saveEnergy(let on):
      preferences.saveEnergy = on
    case .settings(.startInControl(let on)):
      preferences.startsInControl = on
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
    case .talkSize(let step):
      preferences.talk.size = TalkSize(step: step)
    case .talkLanguage(let place):
      preferences.talk.language = MobileSettingsPresenter.talkLanguage(place, of: languages.languages)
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
    default:
      break
    }
  }

  /// Keeps a choice made on the Full Screen page, or by dragging the card of what the person says.
  ///
  /// - Parameter event: The choice.
  func choose(_ event: FullScreenEvent) {
    switch event {
    case .talk(let place):
      preferences.fullScreen.talk = place
    case .tools(let place):
      preferences.fullScreen.tools = FullScreenChoice.sides[place]
    case .handle(let place):
      preferences.fullScreen.handle = FullScreenHandlePlace.allCases[place]
    case .goes(let place):
      preferences.fullScreen.goes = FullScreenGoes.allCases[place]
    case .moves(let place):
      preferences.fullScreen.moves = FullScreenMoves.allCases[place]
    case .opensFull(let opens):
      preferences.fullScreen.opensFull = opens
    case .understood, .stays, .rested, .brought, .teachAgain:
      break
    }
  }

  /// The control shortcut, its recording, the remaps, and when the keys row shows, as Settings and the menu bar show
  /// them.
  ///
  /// - Parameters:
  ///   - rowHelps: Whether the keys row helps over the visit's picture now.
  ///   - mac: The visited Mac's name; nil with no visit.
  /// - Returns: The keyboard's choices.
  func keys(rowHelps: Bool, mac: String?) -> MobileKeysChoice {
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
      talk: preferences.talk,
      talkLanguages: languages.languages,
      keyRow: preferences.keyRow,
      shortcut: session.shortcut,
      mac: mac
    )
  }

  /// Settings as it draws.
  ///
  /// - Parameters:
  ///   - macs: The Macs listed.
  ///   - looks: The names and icons shown.
  ///   - visit: The visit as it shows, if one does.
  ///   - keys: The keyboard's choices (``keys(rowHelps:mac:)``).
  /// - Returns: What it draws; nil while closed.
  func state(
    macs: [ListedMac],
    looks: MacLooks,
    visit: VisitShown?,
    keys: MobileKeysChoice
  ) -> MobileSettingsState? {
    guard session.isOpen else {
      return nil
    }
    return MobileSettingsPresenter.state(
      session: session,
      facts: MobileSettingsFacts(
        ownName: kind.defaultName,
        look: looks.thisDevice,
        keys: keys,
        pointing: preferences.pointingDefault,
        macs: MacPointing.of(macs, picks: preferences.pointing, looks: looks, visit: visit),
        tracking: preferences.trackingSpeed,
        leftHanded: preferences.padPlaces.leftHanded,
        dragLock: preferences.dragLock,
        fullScreen: preferences.fullScreen,
        saveEnergy: preferences.saveEnergy,
        startsInControl: preferences.startsInControl,
        sentFiles: preferences.sentFiles,
        version: version,
        here: kind.here,
        menuBar: kind.menuBar
      )
    )
  }

  // Keeps a draft that was saved: this device's name, or a Mac's look among those chosen for the Macs.
  private func keep(_ saved: MacEdit?) {
    guard let saved else {
      return
    }
    switch saved.mac {
    case .thisDevice:
      preferences.name = saved.look.name
    case .other:
      preferences.macLooks = saved.shown(over: preferences.macLooks)
    }
  }
}
