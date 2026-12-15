import EchoFront
import Foundation
import Observation

/// The person's choices in Settings and Setup, kept in the app's user defaults across launches and updates.
@Observable
final class Preferences {
  private enum Key {
    static let shareThisMac = "shareThisMac"
    static let newMacsControl = "newMacsControl"
    static let showStats = "showStats"
    static let saveEnergy = "saveEnergy"
    static let systemShortcuts = "systemShortcuts"
    static let zoomsToType = "zoomsToType"
    static let controlShortcut = "controlShortcut"
    static let setupDone = "setupDone"
    static let pairAgain = "pairAgain"
    static let listLost = "listLost"
    static let asked = "askedFor."
    static let guideMark = "guideMark"
    static let sidebarHidden = "sidebarHidden"
    static let lastOpened = "lastOpened"
    static let updateCheck = "lastUpdateCheck"
    static let checksForUpdates = "checksForUpdates"
    static let looks = "macLooks"
  }

  @ObservationIgnored private let defaults: PreferenceStore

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

  /// Whether this Mac is shared, as the person left it.
  var shareThisMac: Bool {
    didSet { defaults.set(shareThisMac, forKey: Key.shareThisMac) }
  }

  /// Whether the prompt starts with "Let it control this Mac" on.
  var newMacsControl: Bool {
    didSet { defaults.set(newMacsControl, forKey: Key.newMacsControl) }
  }

  /// Whether a visit opens with the stats showing.
  var showStats: Bool {
    didSet { defaults.set(showStats, forKey: Key.showStats) }
  }

  /// Whether Echo saves while this Mac is in Low Power Mode or its network in Low Data Mode: on unless the person
  /// turned it off.
  var saveEnergy: Bool {
    didSet { defaults.set(saveEnergy, forKey: Key.saveEnergy) }
  }

  /// Whether ⌘Space, ⌘Tab and the like go to the other Mac while its window is key.
  var systemShortcuts: Bool {
    didSet { defaults.set(systemShortcuts, forKey: Key.systemShortcuts) }
  }

  /// Whether typing at Fit into text too small to read shows the other Mac at 100% about where the person types: off
  /// unless the person turned it on, as a Mac's window is often large enough at Fit.
  var zoomsToType: Bool {
    didSet { defaults.set(zoomsToType, forKey: Key.zoomsToType) }
  }

  /// The shortcut that takes control and gives it back.
  var controlShortcut: ControlShortcut {
    // One that can't be written is ⌘Esc again at the next launch; the shortcut chosen works meanwhile.
    didSet { defaults.keepOrClear(controlShortcut, forKey: Key.controlShortcut) }
  }

  /// The permissions the person asked to allow, so a row still off says so in one line.
  private(set) var asked: Set<Permission>

  /// Whether the person finished Setup.
  var setupDone: Bool {
    didSet { defaults.set(setupDone, forKey: Key.setupDone) }
  }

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

  /// When each Mac was last opened from this one, by its paired key or else its address, which its page says.
  var lastOpened: [String: Date] {
    didSet { defaults.keep(moments: lastOpened, forKey: Key.lastOpened) }
  }

  /// The names and icons the person chose for this Mac and the others.
  var looks: MacLooks {
    // Looks that can't be written leave the ones last kept for the next launch; those chosen show meanwhile.
    didSet { defaults.keep(looks, forKey: Key.looks) }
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
    defaults.register([
      Key.newMacsControl: true, Key.saveEnergy: true, Key.systemShortcuts: true, Key.checksForUpdates: true,
    ])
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
    shareThisMac = defaults.bool(forKey: Key.shareThisMac)
    newMacsControl = defaults.bool(forKey: Key.newMacsControl)
    showStats = defaults.bool(forKey: Key.showStats)
    saveEnergy = defaults.bool(forKey: Key.saveEnergy)
    systemShortcuts = defaults.bool(forKey: Key.systemShortcuts)
    zoomsToType = defaults.bool(forKey: Key.zoomsToType)
    checksForUpdates = defaults.bool(forKey: Key.checksForUpdates)
    // One that no longer reads, or that is refused now, as one macOS or Echo's menus took since, is ⌘Esc.
    let kept = macOSKeeps.union(ControlShortcut.macOSFallback)
    controlShortcut =
      defaults.kept(ControlShortcut.self, forKey: Key.controlShortcut)
      .flatMap { $0.refusal(kept: kept, ownKeys: MenuKeys.chords) == nil ? $0 : nil }
      ?? .standard
    setupDone = defaults.bool(forKey: Key.setupDone)
    pairAgain = defaults.bool(forKey: Key.pairAgain)
    listLost = defaults.bool(forKey: Key.listLost)
    sidebarHidden = defaults.bool(forKey: Key.sidebarHidden)
    lastOpened = defaults.keptMoments(forKey: Key.lastOpened)
    // Looks from another version that no longer read are dropped: each Mac shows its own name and icon again.
    looks = defaults.kept(forKey: Key.looks) ?? MacLooks()
    asked = Set(Permission.allCases.filter { defaults.bool(forKey: Key.asked + $0.rawValue) })
    // A mark from another version that no longer reads is dropped, as an old one is.
    guideMark = defaults.kept(forKey: Key.guideMark)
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
      systemShortcuts: systemShortcuts,
      zoomsToType: zoomsToType,
      checksForUpdates: checksForUpdates,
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
