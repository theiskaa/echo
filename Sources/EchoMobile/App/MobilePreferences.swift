import EchoFront
import EchoUI
import Foundation
import Observation

/// What this device keeps in its user defaults across launches: the name the Macs see it by, when each Mac was last
/// opened from it, the person's choice in the window, which Echo opens on again, the visit the stage left as the scene
/// went to the background, which a scene made again soon after dials again, the control shortcut, whether ⌥Tab and
/// ⌥Space send ⌘Tab and ⌘Space, how many times the line about switching apps on the Mac has shown, when the keys row
/// shows, whether its keys play haptics, whether ⌘. goes as Esc, the key that makes a trackpad's swipe the Mac's, how
/// many times the tip about pasting from the keys row has shown, how fingers point on each Mac's picture and on a Mac
/// with no pick, whether the tip about the Mac trackpad's gestures has shown, whether Echo saves energy in Low Power
/// Mode and Low Data Mode, the names and icons chosen for the Macs, the keys row as the person arranged it with their
/// own shortcuts, whether its middle has shown that it scrolls, the zoom each Mac's displays were last left at, the
/// zoom the picture zooms to as the keyboard comes over text too small to type into and whether it does, how fast
/// Trackpad mode's pointer goes, the places on Trackpad mode's pad as the person has them, and the Macs each paired Mac
/// said its tailnet has.
@Observable
final class MobilePreferences {
  nonisolated private enum Key {
    static let name = "name"
    static let lastOpened = "lastOpened"
    static let choice = "choice"
    static let left = "left"
    static let controlShortcut = "controlShortcut"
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
    static let gestureTip = "gestureTip"
    static let saveEnergy = "saveEnergy"
    static let macLooks = "macLooks"
    static let keyRow = "keyRow"
    static let keyRowNudged = "keyRowNudged"
    static let zooms = "zooms"
    static let typingZoom = "typingZoom"
    static let zoomsToType = "zoomsToType"
    static let tailnets = "tailnets"
    static let trackingSpeed = "trackingSpeed"
    static let trackpadLesson = "trackpadLessonDone"
    static let leftHanded = "leftHanded"
    static let dragLock = "dragLock"
    static let padCornerUsed = "padCornerUsed"
  }

  // The zoom to type at first: 100%.
  private static let firstTypingZoom: Double = 1

  @ObservationIgnored private let defaults: UserDefaults
  @ObservationIgnored private let kind: DeviceKind

  /// This device's name as the person typed it; nil, or nothing but spaces, keeps its kind's own name.
  var name: String? {
    didSet { defaults.set(name, forKey: Key.name) }
  }

  /// When each Mac was last opened from this device, by its paired key or else its address, which its page says.
  var lastOpened: [String: Date] {
    didSet { defaults.keep(moments: lastOpened, forKey: Key.lastOpened) }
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
    didSet { defaults.keepOrClear(controlShortcut, forKey: Key.controlShortcut) }
  }

  /// Whether ⌥Tab and ⌥Space go to the Mac as ⌘Tab and ⌘Space while controlling: on unless the person turned it off.
  var remaps: Bool {
    didSet { defaults.set(remaps, forKey: Key.remaps) }
  }

  /// How many times the line about switching apps on the Mac has shown, as it shows at most twice ever.
  var switchHints: Int {
    didSet { defaults.set(switchHints, forKey: Key.switchHints) }
  }

  /// When the keys row shows while controlling, as the person chose with Show Keys: Automatically unless they chose
  /// Always, as a Magic Keyboard has no Esc, or Never.
  var showKeys: ShowKeys {
    didSet { defaults.set(showKeys.rawValue, forKey: Key.showsKeys) }
  }

  /// Whether the keys row's keys play haptics, where the device plays them: on unless the person turned them off.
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
    didSet { defaults.set(saveEnergy, forKey: Key.saveEnergy) }
  }

  /// The names and icons the person chose for the Macs here, by each Mac's ``ListedMac/choiceID``; this device's own is
  /// its name (``looks``).
  var macLooks: MacLooks {
    // Looks that can't be written leave the ones last kept for the next launch; those chosen show meanwhile.
    didSet { defaults.keep(macLooks, forKey: Key.macLooks) }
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

  /// The zoom each Mac's displays were last left at, by the Mac's paired key or else its address, then by the display's
  /// number there; a display with none opens at Fit. Forget clears a Mac's.
  var zooms: [String: [String: KeptZoom]] {
    // Zooms that can't be written leave the ones last kept for the next launch.
    didSet { defaults.keep(zooms, forKey: Key.zooms) }
  }

  /// The zoom the picture zooms to as Echo's keyboard comes over text too small to type into, in screen points for
  /// each of the Mac's points: 100% until the person pinches to another while typing.
  var typingZoom: Double {
    didSet { defaults.set(typingZoom, forKey: Key.typingZoom) }
  }

  /// Whether the picture zooms in as Echo's keyboard comes over text too small to type into and keeps the caret in
  /// sight, as Settings' Zoom to Type says: on unless the person turned it off.
  var zoomsToType: Bool {
    didSet { defaults.set(zoomsToType, forKey: Key.zoomsToType) }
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
  init(_ defaults: UserDefaults, kind: DeviceKind) {
    self.defaults = defaults
    self.kind = kind
    defaults.register(
      defaults: [
        Key.remaps: true, Key.haptics: true, Key.periodEscapes: true, Key.saveEnergy: true,
        Key.typingZoom: Self.firstTypingZoom, Key.zoomsToType: true,
        Key.trackingSpeed: TrackingSpeed.standard.rawValue,
      ]
    )
    name = defaults.string(forKey: Key.name)
    let macs = Self.keptMacs(in: defaults)
    lastOpened = macs.lastOpened
    let kept = defaults.string(forKey: Key.choice)
    choice = kept.flatMap(MobileChoice.init(rawValue:)) ?? MobileChoice()
    left = defaults.string(forKey: Key.left)
      .flatMap(StageLeft.init(rawValue:))
    // One that no longer reads, or that is refused now, is ⌘/.
    controlShortcut =
      defaults.kept(ControlShortcut.self, forKey: Key.controlShortcut)
      .flatMap { $0.refusal == nil ? $0 : nil } ?? .standard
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
    gestureTipShown = defaults.bool(forKey: Key.gestureTip)
    trackpadLessonDone = defaults.bool(forKey: Key.trackpadLesson)
    saveEnergy = defaults.bool(forKey: Key.saveEnergy)
    keyRow = KeyRowChoice(data: defaults.data(forKey: Key.keyRow))
    keyRowNudged = defaults.bool(forKey: Key.keyRowNudged)
    typingZoom = defaults.double(forKey: Key.typingZoom)
    zoomsToType = defaults.bool(forKey: Key.zoomsToType)
    trackingSpeed = TrackingSpeed(step: defaults.integer(forKey: Key.trackingSpeed))
    dragLock = defaults.bool(forKey: Key.dragLock)
    padPlaces = PadPlacesState(
      leftHanded: defaults.bool(forKey: Key.leftHanded),
      cornerUsed: defaults.bool(forKey: Key.padCornerUsed)
    )
    // Zooms from another version that no longer read are dropped: each display opens at Fit.
    zooms = defaults.kept(forKey: Key.zooms) ?? [:]
    macLooks = macs.looks
    // Lists from another version that no longer read are dropped: the next session with each Mac hands it over again.
    tailnets = defaults.kept(forKey: Key.tailnets) ?? KeptTailnets()
  }

  /// The names and icons chosen for the Macs and when each was last opened, as kept now, for a reader with no window:
  /// nothing is registered or written. Looks from another version that no longer read are dropped: each Mac shows its
  /// own name and icon again.
  ///
  /// - Parameter defaults: Where they are kept.
  /// - Returns: The looks, and when each Mac was last opened, by its paired key or else its address.
  nonisolated static func keptMacs(in defaults: UserDefaults) -> (looks: MacLooks, lastOpened: [String: Date]) {
    (defaults.kept(forKey: Key.macLooks) ?? MacLooks(), defaults.keptMoments(forKey: Key.lastOpened))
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
