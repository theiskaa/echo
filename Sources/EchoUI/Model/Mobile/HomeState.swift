/// The home on iOS, the list the window opens on: its title and Settings in its bar, the button that adds a Mac at its
/// foot, a card first, of the Mac a visit is open to or else of the Mac opened last, the other paired Macs under a
/// heading only after a card, the Macs found nearby under theirs, what it says while it has no Mac, and each paired
/// Mac's menu with the editor it opens.
public struct HomeState: Equatable, Sendable {
  /// "Echo".
  public var title: String
  /// The button that floats at the list's foot: it scans a Mac's code where the device can scan, and opens the page
  /// for adding a Mac where it can't. Its words show only on the home with no Mac, "Scan Code" or "Add a Mac", where it
  /// is the one thing to do; with a Mac it is its symbol alone, read as "Add a Mac". Nil before the Macs are read.
  public var add: HomeAction?
  /// Whether the button shows its words, blue, as the one thing to do: on the home with no Mac.
  public var addLabelled: Bool
  /// "Settings", the bar's gear.
  public var settings: String
  /// The Mac a visit is open to, once that Mac let this device in and until the visit ends.
  public var openNow: OpenNowState?
  /// The paired Mac opened last, while no visit is open.
  public var last: LastMacState?
  /// "Other Macs", over the paired Macs after a card; nil with no card, where they have no heading.
  public var heading: String?
  /// The other paired Macs, the one opened last first.
  public var macs: [HomeMacState]
  /// "Nearby", over the Macs found and never paired; nil with none.
  public var nearbyHeading: String?
  /// The Macs found nearby and never paired, in the order they were found.
  public var nearby: [HomeMacState]
  /// "Looking for your Macs…", while no Mac is listed yet and a look is under way.
  public var looking: String?
  /// What it says with no Mac and no look under way; nil until the paired Macs are read.
  public var empty: HomeEmptyState?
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
    self.heading = heading
    self.macs = macs
    self.nearbyHeading = nearbyHeading
    self.nearby = nearby
    self.looking = looking
    self.empty = empty
    self.menu = menu
    self.editor = editor
  }

  /// Whether the button floats over the list: not while the home with no Mac has the page for adding a Mac beside
  /// it, which offers the same.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether it floats.
  public func floatsAdd(oneColumn: Bool) -> Bool {
    add != nil && (empty == nil || oneColumn)
  }
}
