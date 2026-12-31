import EchoFront
import EchoUI
import Foundation
import Observation

/// What this device keeps in its user defaults across launches: the name the Macs see it by, when each Mac was last
/// opened from it, the person's choice in the window, which Echo opens on again, the visit the stage left as the scene
/// went to the background, which a scene made again soon after dials again, the control shortcut, whether ⌥Tab and
/// ⌥Space send ⌘Tab and ⌘Space, how many times the line about switching apps on the Mac has shown, when the keys row
/// shows, whether Echo plays haptics, whether ⌘. goes as Esc, the key that makes a trackpad's swipe the Mac's, how many
/// times the tip about pasting from the keys row has shown, how fingers point on each Mac's picture and on a Mac with
/// no pick, whether Live and Line show over the keyboard, whether the tip about the Mac trackpad's gestures has shown,
/// whether Echo saves energy in Low Power Mode and Low Data Mode, the names and icons chosen for the Macs, the keys row
/// as the person arranged it with their own shortcuts, whether its middle has shown that it scrolls, the zoom each
/// Mac's displays were last left at, the display each Mac always opens on, the zoom the picture zooms to as the
/// keyboard comes over text too small to type into and whether it does, how fast Trackpad mode's pointer goes, the
/// places on Trackpad mode's pad as the person has them, the Macs each paired Mac said its tailnet has, the actions
/// last run from the command palette, how large the words show as the person talks to type and the language they talk,
/// full screen as the person has it, and where files sent or pasted go on the Macs.
@Observable
final class MobilePreferences {
  private enum Key {
    static let name = "name"
    static let choice = "choice"
    static let left = "left"
    static let remaps = "remaps"
    static let switchHints = "switchHints"
    static let showsKeys = "showsKeys"
    static let haptics = "haptics"
    static let periodEscapes = "periodEscapes"
    static let swipeKey = "swipeKey"
    static let pasteTips = "pasteTips"
    static let pointing = "pointing"
    static let pointingDefault = "pointingDefault"
    static let lines = "typingLines"
    static let lineTyping = "lineTyping"
    static let gestureTip = "gestureTip"
    static let keyRow = "keyRow"
    static let keyRowNudged = "keyRowNudged"
    static let arrowsKnown = "arrowsKnown"
    static let typingZoom = "typingZoom"
    static let tailnets = "tailnets"
    static let trackingSpeed = "trackingSpeed"
    static let trackpadLesson = "trackpadLessonDone"
    static let leftHanded = "leftHanded"
    static let dragLock = "dragLock"
    static let padCornerUsed = "padCornerUsed"
    static let talkSize = "talkSize"
    static let talkLanguage = "talkLanguage"
    static let windowLook = "windowLook"
    static let windowZoom = "windowZoom"
    static let fullScreenToolsLeading = "fullScreenToolsLeading"
    static let fullScreenHandle = "fullScreenHandle"
    static let fullScreenGoes = "fullScreenGoes"
    static let fullScreenMoves = "fullScreenMoves"
    static let opensFullScreen = "opensFullScreen"
    static let fullScreenTalk = "fullScreenTalk"
    static let fullScreenTalksSent = "fullScreenTalksSent"
    static let fullScreenTaught = "fullScreenTaught"
  }

  // The zoom to type at first: 100%.
  private static let firstTypingZoom: Double = 1

  @ObservationIgnored private let defaults: PreferenceStore
  @ObservationIgnored private let kind: DeviceKind

  /// The choices the Mac keeps alike: when each Mac was last opened, the Macs' names and icons, Save Energy, Zoom to
  /// Type and the control shortcut.
  let shared: SharedPreferences

  /// This device's name as the person typed it; nil, or nothing but spaces, keeps its kind's own name.
  var name: String? {
    didSet { defaults.set(name, forKey: Key.name) }
  }

  /// When each Mac was last opened from this device, by its paired key or else its address, which its page says.
  var lastOpened: [String: Date] {
    get { shared.lastOpened }
    set { shared.lastOpened = newValue }
  }

  /// The row chosen in the window and which column is in front, kept as they change: iOS may end Echo in the
  /// background, and it opens on them again.
  var choice: MobileChoice {
    didSet { defaults.set(choice.rawValue, forKey: Key.choice) }
  }

  /// The visit the stage left as the scene went away, kept by the stage alone (``StageController``): until the visit
  /// carries on or ends, or a scene made again after iOS ended Echo takes it.
  var left: StageLeft? {
    didSet { defaults.set(left?.rawValue, forKey: Key.left) }
  }

  /// The shortcut that takes control and gives it back: ⌘/ unless the person picked another.
  var controlShortcut: ControlShortcut {
    get { shared.controlShortcut }
    set { shared.controlShortcut = newValue }
  }

  /// Whether ⌥Tab and ⌥Space go to the Mac as ⌘Tab and ⌘Space while controlling: on unless the person turned it off.
  var remaps: Bool {
    didSet { defaults.set(remaps, forKey: Key.remaps) }
  }

  /// How many times the line about switching apps on the Mac has shown, as it shows at most twice ever.
  var switchHints: Int {
    didSet { defaults.set(switchHints, forKey: Key.switchHints) }
  }

  /// When the keys row shows while controlling, as the person chose with Show Keys: When I touch unless they chose
  /// Always, as a Magic Keyboard has no Esc, or Never.
  var showKeys: ShowKeys {
    didSet { defaults.set(showKeys.rawValue, forKey: Key.showsKeys) }
  }

  /// Whether Echo plays haptics, where the device plays them: on unless the person turned them off.
  var haptics: Bool {
    didSet { defaults.set(haptics, forKey: Key.haptics) }
  }

  /// Whether ⌘., which iPadOS gives as a bare Escape, goes to the Mac as Esc: on unless the person turned it off.
  var periodEscapes: Bool {
    didSet { defaults.set(periodEscapes, forKey: Key.periodEscapes) }
  }

  /// The key that, held on a keyboard, makes a trackpad's two-finger swipe the Mac trackpad's three-finger one: ⌃
  /// unless the person chose ⌥ or Off.
  var swipeKey: SwipeKey {
    didSet { defaults.set(swipeKey.rawValue, forKey: Key.swipeKey) }
  }

  /// How many times the tip about pasting from the keys row without being asked has shown, as it shows once ever.
  var pasteTips: Int {
    didSet { defaults.set(pasteTips, forKey: Key.pasteTips) }
  }

  /// How fingers point on each Mac's picture, by touch or as a trackpad, as the person last picked it there, by the
  /// Mac's paired key or else its address; a Mac with no pick points as its window's room says.
  var pointing: [String: TouchMode] {
    didSet { defaults.set(pointing.mapValues(\.rawValue), forKey: Key.pointing) }
  }

  /// The Macs the person last typed on in Line, by the Mac's paired key or else its address; every other Mac types
  /// Live. Only the choice is kept, never a line.
  var lines: Set<String> {
    didSet { defaults.set(lines.sorted(), forKey: Key.lines) }
  }

  /// Whether Live and Line show over Echo's keyboard, as Settings' Line Typing says: off, so every key goes as it is
  /// typed, until the person turns it on. Off, no Mac types in Line, whatever ``lines`` keeps for when it is on again.
  var lineTyping: Bool {
    didSet { defaults.set(lineTyping, forKey: Key.lineTyping) }
  }

  /// How fingers point on a Mac the person picked no way for, as they chose in Settings: Trackpad until they choose,
  /// Touch, or nil, Automatically, for the way its picture's room says.
  var pointingDefault: TouchMode? {
    didSet { defaults.set(TouchMode.kept(pointingDefault), forKey: Key.pointingDefault) }
  }

  /// Whether the tip about the Mac trackpad's gestures has shown, as it shows once ever.
  var gestureTipShown: Bool {
    didSet { defaults.set(gestureTipShown, forKey: Key.gestureTip) }
  }

  /// Whether the trackpad's lesson ran to its end or was skipped on this device, so it shows again only when asked for.
  var trackpadLessonDone: Bool {
    didSet { defaults.set(trackpadLessonDone, forKey: Key.trackpadLesson) }
  }

  /// Whether Echo saves energy while Low Power Mode or Low Data Mode is on, as Settings' Save Energy says: on unless
  /// the person turned it off.
  var saveEnergy: Bool {
    get { shared.saveEnergy }
    set { shared.saveEnergy = newValue }
  }

  /// Whether a Mac opened from this device is controlled from its first picture, where it lets this device control it,
  /// as Settings' Start in Control says: off unless the person turned it on.
  var startsInControl: Bool {
    get { shared.startsInControl }
    set { shared.startsInControl = newValue }
  }

  /// The names and icons the person chose for the Macs here, by each Mac's ``ListedMac/choiceID``; this device's own is
  /// its name (``looks``).
  var macLooks: MacLooks {
    get { shared.macLooks }
    set { shared.macLooks = newValue }
  }

  /// The keys row as the person arranged it and their own shortcuts, kept as one value; the standard row until they
  /// change it. A row read and mended is never written back by reading alone.
  var keyRow: KeyRowChoice {
    didSet { defaults.set(keyRow.data, forKey: Key.keyRow) }
  }

  /// Whether the keys row's middle has shown that it scrolls, by sliding once or by its tip, as it does once ever.
  var keyRowNudged: Bool {
    didSet { defaults.set(keyRowNudged, forKey: Key.keyRowNudged) }
  }

  /// Whether the person knows the arrows are slid on: they pressed one so, or the tip said it, as it does once ever.
  var arrowsKnown: Bool {
    didSet { defaults.set(arrowsKnown, forKey: Key.arrowsKnown) }
  }

  /// The zoom each Mac's displays were last left at, by the Mac's paired key or else its address, then by the display's
  /// number there; a display with none opens at Fit. Forget clears a Mac's.
  var zooms: [String: [String: KeptZoom]] {
    get { shared.zooms }
    set { shared.zooms = newValue }
  }

  /// The zoom the picture zooms to as Echo's keyboard comes over text too small to type into, in screen points for
  /// each of the Mac's points: 100% until the person pinches to another while typing.
  var typingZoom: Double {
    didSet { defaults.set(typingZoom, forKey: Key.typingZoom) }
  }

  /// Whether the picture zooms in as Echo's keyboard comes over text too small to type into and keeps the caret in
  /// sight, as Settings' Zoom to Type says: on unless the person turned it off.
  var zoomsToType: Bool {
    get { shared.zoomsToType }
    set { shared.zoomsToType = newValue }
  }

  /// How fast Trackpad mode's pointer goes, as the person set it in Settings › Touch: the standard until they move it.
  var trackingSpeed: TrackingSpeed {
    didSet { defaults.set(trackingSpeed.rawValue, forKey: Key.trackingSpeed) }
  }

  /// Whether a drag on Trackpad mode's pad that moved holds after its finger lifts until a tap drops it, as Settings ›
  /// Touch's Dragging says: off, so it drops shortly after the lift, until the person chooses.
  var dragLock: Bool {
    didSet { defaults.set(dragLock, forKey: Key.dragLock) }
  }

  /// The corner on Trackpad mode's pad as the person has it: on its left with Left Hand on in Settings › Touch, and
  /// whether it was ever used, as it shows faintly until it first is.
  var padPlaces: PadPlacesState {
    didSet {
      defaults.set(padPlaces.leftHanded, forKey: Key.leftHanded)
      defaults.set(padPlaces.cornerUsed, forKey: Key.padCornerUsed)
    }
  }

  /// How large the words show as the person talks to type, and the language they talk, as Settings › Keyboard says: the
  /// standard size and the first of their languages until they choose.
  var talk: TalkChoice {
    didSet {
      defaults.set(talk.size.rawValue, forKey: Key.talkSize)
      defaults.set(talk.language, forKey: Key.talkLanguage)
    }
  }

  /// How the card of the Mac's windows shows them, and whether the picture zooms to one, as the card's menu says.
  var windowCard: WindowCardChoice {
    didSet {
      defaults.set(windowCard.look.rawValue, forKey: Key.windowLook)
      defaults.set(windowCard.zooms, forKey: Key.windowZoom)
    }
  }

  /// Full screen as Settings › Full Screen has it, and whether the person was told how it works.
  var fullScreen: FullScreenChoice {
    didSet {
      defaults.set(fullScreen.tools == .leading, forKey: Key.fullScreenToolsLeading)
      defaults.set(fullScreen.handle.rawValue, forKey: Key.fullScreenHandle)
      defaults.set(fullScreen.goes.rawValue, forKey: Key.fullScreenGoes)
      defaults.set(fullScreen.moves.rawValue, forKey: Key.fullScreenMoves)
      defaults.set(fullScreen.talk.rawValue, forKey: Key.fullScreenTalk)
      defaults.set(fullScreen.talksSent, forKey: Key.fullScreenTalksSent)
      defaults.set(fullScreen.opensFull, forKey: Key.opensFullScreen)
      defaults.set(fullScreen.taught, forKey: Key.fullScreenTaught)
    }
  }

  /// Where files sent from a picker or pasted go on every Mac, as Settings' Files says: saved in the Mac's
  /// Downloads, in Echo, until the person chooses to place them where they work.
  var sentFiles: SentFiles {
    get { shared.sentFiles }
    set { shared.sentFiles = newValue }
  }

  /// Where the person is in the introduction (``SharedPreferences/introduction``).
  var introduction: IntroductionProgress {
    get { shared.introduction }
    set { shared.introduction = newValue }
  }

  /// The Macs each paired Mac handed over from its tailnet, which this device asks as its own tailnet.
  var tailnets: KeptTailnets {
    // Lists that can't be written leave the ones last kept for the next launch.
    didSet { defaults.keep(tailnets, forKey: Key.tailnets) }
  }

  /// Reads the choices.
  ///
  /// - Parameters:
  ///   - defaults: Where they are kept.
  ///   - kind: The kind of device, whose name and icon the Macs see until the person names it.
  init(_ defaults: PreferenceStore, kind: DeviceKind) {
    self.defaults = defaults
    self.kind = kind
    defaults.register(
      [
        Key.remaps: true, Key.haptics: true, Key.periodEscapes: true, Key.typingZoom: Self.firstTypingZoom,
        Key.trackingSpeed: TrackingSpeed.standard.rawValue, Key.talkSize: TalkSize.standard.rawValue,
        Key.windowZoom: true,
      ]
    )
    shared = SharedPreferences(defaults, defaults: .mobile)
    name = defaults.string(forKey: Key.name)
    let kept = defaults.string(forKey: Key.choice)
    choice = kept.flatMap(MobileChoice.init(rawValue:)) ?? MobileChoice()
    left = defaults.string(forKey: Key.left)
      .flatMap(StageLeft.init(rawValue:))
    remaps = defaults.bool(forKey: Key.remaps)
    switchHints = defaults.integer(forKey: Key.switchHints)
    // The switch it once was reads as its number, off as Automatically and on as Always.
    showKeys = ShowKeys(rawValue: defaults.integer(forKey: Key.showsKeys)) ?? .automatically
    haptics = defaults.bool(forKey: Key.haptics)
    periodEscapes = defaults.bool(forKey: Key.periodEscapes)
    swipeKey =
      defaults.string(forKey: Key.swipeKey)
      .flatMap(SwipeKey.init(rawValue:)) ?? .control
    pasteTips = defaults.integer(forKey: Key.pasteTips)
    let picked = defaults.dictionary(forKey: Key.pointing) as? [String: String] ?? [:]
    pointing = picked.compactMapValues(TouchMode.init(rawValue:))
    pointingDefault = TouchMode.preferred(kept: defaults.string(forKey: Key.pointingDefault))
    lines = Set(defaults.stringArray(forKey: Key.lines) ?? [])
    lineTyping = defaults.bool(forKey: Key.lineTyping)
    gestureTipShown = defaults.bool(forKey: Key.gestureTip)
    trackpadLessonDone = defaults.bool(forKey: Key.trackpadLesson)
    keyRow = KeyRowChoice(data: defaults.data(forKey: Key.keyRow))
    keyRowNudged = defaults.bool(forKey: Key.keyRowNudged)
    arrowsKnown = defaults.bool(forKey: Key.arrowsKnown)
    typingZoom = defaults.double(forKey: Key.typingZoom)
    trackingSpeed = TrackingSpeed(step: defaults.integer(forKey: Key.trackingSpeed))
    dragLock = defaults.bool(forKey: Key.dragLock)
    padPlaces = PadPlacesState(
      leftHanded: defaults.bool(forKey: Key.leftHanded),
      cornerUsed: defaults.bool(forKey: Key.padCornerUsed)
    )
    talk = TalkChoice(
      size: TalkSize(step: defaults.integer(forKey: Key.talkSize)),
      language: defaults.string(forKey: Key.talkLanguage)
    )
    windowCard = WindowCardChoice(
      look: WindowCardLook(rawValue: defaults.integer(forKey: Key.windowLook)) ?? .pictures,
      zooms: defaults.bool(forKey: Key.windowZoom)
    )
    fullScreen = Self.fullScreen(defaults)
    // Lists from another version that no longer read are dropped: the next session with each Mac hands it over again.
    tailnets = defaults.kept(forKey: Key.tailnets) ?? KeptTailnets()
  }

  // Full screen as it was kept; what doesn't read, as from another version, is as it is until the person chooses.
  private static func fullScreen(_ defaults: PreferenceStore) -> FullScreenChoice {
    var choice = FullScreenChoice(talksSent: defaults.integer(forKey: Key.fullScreenTalksSent))
    choice.tools = defaults.bool(forKey: Key.fullScreenToolsLeading) ? .leading : .trailing
    choice.handle =
      defaults.string(forKey: Key.fullScreenHandle)
      .flatMap(FullScreenHandlePlace.init(rawValue:)) ?? .trailing
    choice.goes =
      defaults.string(forKey: Key.fullScreenGoes)
      .flatMap(FullScreenGoes.init(rawValue:)) ?? .touch
    choice.moves =
      defaults.string(forKey: Key.fullScreenMoves)
      .flatMap(FullScreenMoves.init(rawValue:)) ?? .edge
    choice.talk =
      defaults.string(forKey: Key.fullScreenTalk)
      .flatMap(TalkEdge.init(rawValue:)) ?? .bottom
    choice.opensFull = defaults.bool(forKey: Key.opensFullScreen)
    choice.taught = defaults.bool(forKey: Key.fullScreenTaught)
    return choice
  }

  /// The choices for the keys that go to the Mac.
  var keyboard: KeyboardChoice {
    KeyboardChoice(
      shortcut: controlShortcut,
      remaps: remaps,
      periodEscapes: periodEscapes,
      shortcuts: keyRow.shortcuts,
      commands: keyRow.panelCommands,
      swipeKey: swipeKey
    )
  }

  /// This device's name and icon, and the Macs' as shown here: the device's as chosen, and each Mac's as chosen here,
  /// else its own.
  var looks: MacLooks {
    looks(showing: nil)
  }

  /// The looks with a draft of a name in place, as everything shows them while it is typed: this device's name, which
  /// keeps its kind's icon, or a Mac's name and icon.
  ///
  /// - Parameter draft: The name being changed, if one is.
  /// - Returns: The looks shown.
  func looks(showing draft: MacEdit?) -> MacLooks {
    var looks = draft.map { $0.shown(over: macLooks) } ?? macLooks
    let kept = name.flatMap { MacName.chosen($0, own: kind.defaultName) }
    let named = draft?.mac == .thisDevice ? draft?.look.name : kept
    looks.thisDevice = MacLook(name: named, icon: kind.icon)
    return looks
  }

  /// The name the Macs see this device by.
  var shownName: String {
    looks.thisDevice.shownName(own: kind.defaultName)
  }
}
