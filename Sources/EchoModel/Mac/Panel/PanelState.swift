import CoreGraphics
import Foundation

/// What the menu bar panel draws: sharing, who is using this Mac, the other Macs, then Settings and Quit.
public struct PanelState: Equatable, Sendable {
  /// "Share this Mac".
  public var shareTitle: String
  /// What sharing means now.
  public var shareDetail: String
  /// Whether this Mac is shared.
  public var isSharing: Bool
  /// Whether the person may switch sharing now: not while an update hands it over.
  public var canShare: Bool
  /// A problem with a way forward, such as sharing failing to start, if any.
  public var callout: PanelCallout?
  /// A problem with no button, such as this Mac's key failing to read, said in one line.
  public var problemLine: String?
  /// The Mac using this one, if any.
  public var person: PanelPerson?
  /// "Your Macs".
  public var section: String
  /// The other Macs.
  public var macs: [PanelMac]
  /// Whether the list is empty while a look is under way, so it says it is looking.
  public var isLooking: Bool
  /// "Looking for your Macs…".
  public var lookingTitle: String
  /// "No other Macs yet".
  public var emptyTitle: String
  /// What to do on the other Mac.
  public var emptyDetail: String
  /// "Open Setup".
  public var openSetup: String
  /// "Pair iPhone or iPad…", above Settings while this Mac is shared; nil otherwise.
  public var pairCode: String?
  /// "Settings…".
  public var settings: String
  /// Settings' shortcut, as written.
  public var settingsKeys: String
  /// Settings' key, with ⌘.
  public var settingsKey: Character
  /// The update command.
  public var checkUpdates: String
  /// "Quit Echo".
  public var quit: String
  /// Quit's shortcut, as written.
  public var quitKeys: String
  /// Quit's key, with ⌘.
  public var quitKey: Character

  /// Whether the list is empty and no look is under way, so it says what to do.
  public var isEmpty: Bool {
    macs.isEmpty && !isLooking
  }

  /// The panel's last rows, in order: Pair iPhone or iPad… where it shows, Settings…, the update command and Quit.
  public var menu: [PanelMenuEntry] {
    let pair = pairCode.map { PanelMenuEntry(row: .pairCode, title: $0, event: .pairCode) }
    return [pair].compactMap(\.self) + [
      PanelMenuEntry(row: .settings, title: settings, keys: settingsKeys, shortcut: settingsKey, event: .settings),
      PanelMenuEntry(row: .checkUpdates, title: checkUpdates, event: .checkUpdates),
      PanelMenuEntry(row: .quit, title: quit, keys: quitKeys, shortcut: quitKey, event: .quit),
    ]
  }

  /// Creates the state.
  public init(
    shareTitle: String,
    shareDetail: String,
    isSharing: Bool,
    callout: PanelCallout?,
    problemLine: String?,
    person: PanelPerson?,
    section: String,
    macs: [PanelMac],
    isLooking: Bool,
    lookingTitle: String,
    emptyTitle: String,
    emptyDetail: String,
    openSetup: String,
    settings: String,
    settingsKeys: String,
    settingsKey: Character,
    checkUpdates: String,
    quit: String,
    quitKeys: String,
    quitKey: Character,
    pairCode: String? = nil,
    canShare: Bool = true
  ) {
    self.pairCode = pairCode
    self.canShare = canShare
    self.shareTitle = shareTitle
    self.shareDetail = shareDetail
    self.isSharing = isSharing
    self.callout = callout
    self.problemLine = problemLine
    self.person = person
    self.section = section
    self.macs = macs
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.emptyTitle = emptyTitle
    self.emptyDetail = emptyDetail
    self.openSetup = openSetup
    self.settings = settings
    self.settingsKeys = settingsKeys
    self.settingsKey = settingsKey
    self.checkUpdates = checkUpdates
    self.quit = quit
    self.quitKeys = quitKeys
    self.quitKey = quitKey
  }
}
