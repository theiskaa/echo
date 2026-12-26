import EchoFront
import EchoUI
import Foundation
import Observation

/// The person's choices in Settings and the introduction, kept in the app's user defaults across launches and updates.
@Observable
final class Preferences {
  private enum Key {
    static let shareThisMac = "shareThisMac"
    static let sharingChosen = "sharingChosen"
    static let hasShared = "hasShared"
    static let newMacsControl = "newMacsControl"
    static let showStats = "showStats"
    static let systemShortcuts = "systemShortcuts"
    // Only read: an Echo from before the introduction kept it once its first window was finished.
    static let setupDone = "setupDone"
    static let pairAgain = "pairAgain"
    static let listLost = "listLost"
    static let asked = "askedFor."
    static let guideMark = "guideMark"
    static let sidebarHidden = "sidebarHidden"
    static let updateCheck = "lastUpdateCheck"
    static let checksForUpdates = "checksForUpdates"
    static let paletteRecents = "paletteRecents"
    static let statusColor = "statusColor"
  }

  @ObservationIgnored private let defaults: PreferenceStore

  /// The choices iOS keeps alike: when each Mac was last opened, the Macs' names and icons, Save Energy, Zoom to Type
  /// and the control shortcut.
  let shared: SharedPreferences

  /// Whether the saved choices couldn't be read as kept at launch, so some may read as a first launch's.
  let choicesUnread: Bool

  /// When Echo last checked its update feed.
  var lastUpdateCheck: Date? {
    get { defaults.object(forKey: Key.updateCheck) as? Date }
    set { defaults.set(newValue, forKey: Key.updateCheck) }
  }

  /// Whether opening the main window checks for a newer Echo by itself, once a day.
  var checksForUpdates: Bool {
    didSet { defaults.set(checksForUpdates, forKey: Key.checksForUpdates) }
  }

  /// The status colour: macOS's accent unless the person chose one.
  var statusColor: StatusColor {
    didSet { defaults.set(statusColor.rawValue, forKey: Key.statusColor) }
  }

  /// Whether this Mac is shared, as the person left it.
  var shareThisMac: Bool {
    didSet { defaults.set(shareThisMac, forKey: Key.shareThisMac) }
  }

  /// Whether the person ever said if this Mac is shared. Echo writes ``shareThisMac`` by itself after each update, so
  /// that being kept says nothing.
  var sharingChosen: Bool {
    didSet { defaults.set(sharingChosen, forKey: Key.sharingChosen) }
  }

  /// Whether this Mac was ever shared, so macOS has asked what it asks the first time.
  var hasShared: Bool {
    didSet { defaults.set(hasShared, forKey: Key.hasShared) }
  }

  /// Whether the prompt starts with "Let it control this Mac" on.
  var newMacsControl: Bool {
    didSet { defaults.set(newMacsControl, forKey: Key.newMacsControl) }
  }

  /// Whether the stats show over the other Mac's picture: Show stats in Settings and Stats on the window are this one
  /// choice.
  var showStats: Bool {
    didSet { defaults.set(showStats, forKey: Key.showStats) }
  }

  /// Whether Echo saves while this Mac is in Low Power Mode or its network in Low Data Mode: on unless the person
  /// turned it off.
  var saveEnergy: Bool {
    get { shared.saveEnergy }
    set { shared.saveEnergy = newValue }
  }

  /// Whether a Mac opened from this one is controlled from its first picture, where it lets this Mac control it, as
  /// Settings' Start in Control says: off unless the person turned it on.
  var startsInControl: Bool {
    get { shared.startsInControl }
    set { shared.startsInControl = newValue }
  }

  /// Whether ⌘Space, ⌘Tab and the like go to the other Mac while its window is key.
  var systemShortcuts: Bool {
    didSet { defaults.set(systemShortcuts, forKey: Key.systemShortcuts) }
  }

  /// Whether typing at Fit into text too small to read zooms the other Mac in about where the person types: off
  /// unless the person turned it on, as a Mac's window is often large enough at Fit.
  var zoomsToType: Bool {
    get { shared.zoomsToType }
    set { shared.zoomsToType = newValue }
  }

  /// The shortcut that takes control and gives it back.
  var controlShortcut: ControlShortcut {
    get { shared.controlShortcut }
    set { shared.controlShortcut = newValue }
  }

  /// The permissions the person asked to allow, so a row still off says so in one line.
  private(set) var asked: Set<Permission>

  /// Whether this Mac's key was made anew, so the Macs paired before must pair again: said until one is paired.
  var pairAgain: Bool {
    didSet { defaults.set(pairAgain, forKey: Key.pairAgain) }
  }

  /// Whether the saved list of paired Macs was lost, so the Macs paired before must pair again: said until one is
  /// paired.
  var listLost: Bool {
    didSet { defaults.set(listLost, forKey: Key.listLost) }
  }

  /// Whether the person hid the main window's sidebar, which the next launch remembers.
  var sidebarHidden: Bool {
    didSet { defaults.set(sidebarHidden, forKey: Key.sidebarHidden) }
  }

  /// Whether a page of the introduction has the main window, so what only its sidebar and pages answer to rests.
  var isIntroducing: Bool {
    shared.introduction.step != nil
  }

  /// When each Mac was last opened from this one, by its paired key or else its address, which its page says.
  var lastOpened: [String: Date] {
    get { shared.lastOpened }
    set { shared.lastOpened = newValue }
  }

  /// The zoom each Mac's displays were left at, by the Mac's paired key or else its address, then by display.
  var zooms: [String: [String: KeptZoom]] {
    get { shared.zooms }
    set { shared.zooms = newValue }
  }

  /// The names and icons the person chose for this Mac and the others.
  var looks: MacLooks {
    get { shared.macLooks }
    set { shared.macLooks = newValue }
  }

  /// The actions run lately from the command palette on this Mac, latest first, which it lists first.
  var paletteRecents: [PaletteAction] {
    didSet { defaults.set(PaletteRecents.kept(paletteRecents), forKey: Key.paletteRecents) }
  }

  /// Where the permission guide was, so it is picked up after Echo reopens; nil when no guide runs.
  var guideMark: GuideMark? {
    // A mark that can't be written only means the guide isn't picked up after reopening; the rows still say
    // what's left.
    didSet { defaults.keepOrClear(guideMark, forKey: Key.guideMark) }
  }

  /// Reads the choices; the first time, control, Save Energy, system shortcuts and checks for updates are on, and the
  /// stats and Zoom to Type off.
  ///
  /// - Parameters:
  ///   - defaults: Where they are kept.
  ///   - saved: The file macOS keeps them in, named for their domain, read only when `defaults` reads that domain as
  ///     empty.
  ///   - macOSKeeps: The shortcuts macOS has on now, which the control shortcut kept can't be.
  init(_ defaults: PreferenceStore = .standard, saved: URL? = nil, macOSKeeps: Set<KeyChord> = []) {
    self.defaults = defaults
    let read = Self.read(defaults, saved: saved)
    defaults.register([Key.newMacsControl: true, Key.systemShortcuts: true, Key.checksForUpdates: true])
    switch read {
    case .read:
      choicesUnread = false
    case .fromFile(let kept):
      Log.preferences.error("The saved choices couldn't be read; they are taken from their file")
      defaults.register(kept)
      choicesUnread = false
    case .unreadable:
      Log.preferences.error("The saved choices and their file couldn't be read; each reads as a first launch's")
      choicesUnread = true
    }
    let setupDone = defaults.bool(forKey: Key.setupDone)
    shared = SharedPreferences(defaults, defaults: .mac(macOSKeeps: macOSKeeps, setupDone: setupDone))
    shareThisMac = defaults.bool(forKey: Key.shareThisMac)
    sharingChosen = defaults.bool(forKey: Key.sharingChosen)
    hasShared = defaults.bool(forKey: Key.hasShared)
    newMacsControl = defaults.bool(forKey: Key.newMacsControl)
    showStats = defaults.bool(forKey: Key.showStats)
    systemShortcuts = defaults.bool(forKey: Key.systemShortcuts)
    checksForUpdates = defaults.bool(forKey: Key.checksForUpdates)
    // A colour kept by another version that isn't known here reads as macOS's.
    let color = defaults.object(forKey: Key.statusColor) as? String
    statusColor = color.flatMap(StatusColor.init) ?? .system
    pairAgain = defaults.bool(forKey: Key.pairAgain)
    listLost = defaults.bool(forKey: Key.listLost)
    sidebarHidden = defaults.bool(forKey: Key.sidebarHidden)
    asked = Set(Permission.allCases.filter { defaults.bool(forKey: Key.asked + $0.rawValue) })
    paletteRecents = PaletteRecents.read(defaults.stringArray(forKey: Key.paletteRecents) ?? [])
    // A mark from another version that no longer reads is dropped, as an old one is.
    guideMark = defaults.kept(forKey: Key.guideMark)
    // Someone who has used Echo for long would be welcomed as new.
    if choicesUnread {
      shared.introduction.setAside()
    }
  }

  /// Reads the person's sharing choice and the lists again, as the copy of Echo an update replaced may have left them
  /// since launch.
  func readAgain() {
    shareThisMac = defaults.bool(forKey: Key.shareThisMac)
    if let kept = defaults.stringArray(forKey: Key.paletteRecents) {
      paletteRecents = PaletteRecents.read(kept)
    }
    shared.readListsAgain()
  }

  /// Keeps `on` as the person's sharing choice for the copy of Echo that opens next: what an install undone after a
  /// crash said it was as it committed.
  ///
  /// - Parameter on: Whether this Mac is shared.
  static func keepSharing(_ on: Bool) {
    PreferenceStore.standard.set(on, forKey: Key.shareThisMac)
  }

  /// The file macOS keeps Echo's choices in.
  static var savedFile: URL {
    URL.libraryDirectory
      .appending(path: "Preferences", directoryHint: .isDirectory)
      .appending(path: Configuration.bundleID)
      .appendingPathExtension("plist")
  }

  // How the choices read: when `defaults` reads its domain, which the file is named for, as empty, what `saved` holds.
  // macOS's preferences service can turn an app away, as it did one launch when it had run out of open files, and
  // every choice then read as a first launch's, sharing off among them. No file is a first launch. Internal, so tests
  // can read it.
  static func read(_ defaults: PreferenceStore, saved: URL?) -> ChoicesRead {
    guard
      let saved,
      defaults.domain(saved.deletingPathExtension().lastPathComponent)?.isEmpty ?? true,
      FileManager.default.fileExists(atPath: saved.path(percentEncoded: false))
    else {
      return .read
    }
    guard let kept = NSDictionary(contentsOf: saved) as? [String: Any] else {
      return .unreadable
    }
    return kept.isEmpty ? .read : .fromFile(kept)
  }

  /// The choices now, for a presenter.
  var values: PreferenceValues {
    PreferenceValues(
      newMacsControl: newMacsControl,
      showStats: showStats,
      saveEnergy: saveEnergy,
      startsInControl: startsInControl,
      systemShortcuts: systemShortcuts,
      zoomsToType: zoomsToType,
      checksForUpdates: checksForUpdates,
      statusColor: statusColor,
      controlShortcut: controlShortcut,
      asked: asked
    )
  }

  /// Notes that the person asked to allow a permission.
  func noteAsked(_ permission: Permission) {
    asked.insert(permission)
    defaults.set(true, forKey: Key.asked + permission.rawValue)
  }
}
