/// The home on iOS, the list the window opens on: its title and Settings in its bar, the button that adds a Mac at its
/// foot, a card first, of the Mac a visit is open to or else of the Mac opened last, under it that Local Network is off
/// for Echo where that may keep a Mac away, the other paired Macs under a heading only after a card, the Macs found
/// nearby under theirs, what it says while it has no Mac, and each paired Mac's menu with the editor it opens.
public struct HomeState: Equatable, Sendable {
  /// "Echo".
  public var title: String
  /// The button at the list's foot, or in the bar in a low room or over a long list: it scans a Mac's code where the
  /// device can scan, and opens the page for adding a Mac where it can't. On the home with no Mac it shows its words,
  /// "Scan Code" or "Add a Device", as the one thing to do unless a Mac found nearby is; with a Mac it is its symbol
  /// alone, read as "Add a Device". Nil before the Macs are read, and beside a page that has it
  /// (``beside(_:adding:)``).
  public var add: HomeAction?
  /// Whether the button stands across the foot with its words: on the home with no Mac.
  public var addLabelled: Bool
  /// "Settings", the bar's gear.
  public var settings: String
  /// The Mac a visit is open to, once that Mac let this device in and until the visit ends.
  public var openNow: OpenNowState?
  /// The paired Mac opened last, while no visit is open.
  public var last: LastMacState?
  /// That Local Network is off for Echo, while a paired Mac is away that only this network reaches; nil otherwise, and
  /// with no Mac, where ``empty`` says it.
  public var localNetwork: LocalNetworkNoteState?
  /// "Other Devices", over the paired Macs after a card; nil with no card, where they have no heading.
  public var heading: String?
  /// The other paired Macs, the one opened last first.
  public var macs: [HomeMacState]
  /// "Nearby", over the Macs found and never paired; nil with none.
  public var nearbyHeading: String?
  /// The Macs found nearby and never paired, in the order they were found.
  public var nearby: [HomeMacState]
  /// "Looking for your devices…", while no Mac is listed yet and a look is under way, said under what to do on the
  /// Mac.
  public var looking: String?
  /// What it says with no paired Mac, also while a look is under way; nil until the paired Macs are read,
  /// and beside a page that says it (``beside(_:adding:)``).
  public var empty: HomeEmptyState?
  /// All it says where the page beside it has what there is to do with no Mac (``beside(_:adding:)``); nil elsewhere.
  public var waits: String?
  /// The menu of each paired Mac's row.
  public var menu: MacRowMenuState
  /// The editor of a Mac's name and icon, while one is changed anywhere, which the home draws by the Mac's row when it
  /// is changed there.
  public var editor: MacEditorState?

  /// Creates the home.
  public init(
    title: String,
    add: HomeAction?,
    addLabelled: Bool = false,
    settings: String,
    openNow: OpenNowState?,
    last: LastMacState? = nil,
    localNetwork: LocalNetworkNoteState? = nil,
    heading: String?,
    macs: [HomeMacState],
    nearbyHeading: String? = nil,
    nearby: [HomeMacState] = [],
    looking: String?,
    empty: HomeEmptyState?,
    menu: MacRowMenuState,
    editor: MacEditorState?
  ) {
    self.title = title
    self.add = add
    self.addLabelled = addLabelled
    self.settings = settings
    self.openNow = openNow
    self.last = last
    self.localNetwork = localNetwork
    self.heading = heading
    self.macs = macs
    self.nearbyHeading = nearbyHeading
    self.nearby = nearby
    self.looking = looking
    self.empty = empty
    self.menu = menu
    self.editor = editor
  }

}
