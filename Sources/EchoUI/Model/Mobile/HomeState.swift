/// The home on iOS, the list the window opens on: its title and Settings in its bar, the button that adds a Mac at its
/// foot, the Mac a visit is open to, the other Macs under a heading only then, what it says while it has none, the hint
/// under them, and each paired Mac's menu with the editor it opens.
public struct HomeState: Equatable, Sendable {
  /// "Echo".
  public var title: String
  /// Add a Mac, the button that floats at the list's foot: it scans a Mac's code where the device can scan, and opens
  /// the page for adding a Mac where it can't; nil while the home has no Mac, where its own buttons, or the page for
  /// adding a Mac beside it, offer the same.
  public var add: HomeAction?
  /// "Settings", the bar's gear.
  public var settings: String
  /// The Mac a visit is open to, once that Mac let this device in and until the visit ends.
  public var openNow: OpenNowState?
  /// "All", over the other Macs while one is open; nil with none open, where the list has no heading.
  public var heading: String?
  /// The other Macs, in the order they are listed.
  public var macs: [HomeMacState]
  /// "Looking for your Macs…", while no Mac is listed yet and a look is under way.
  public var looking: String?
  /// What it says with no Mac and no look under way; nil until the paired Macs are read.
  public var empty: HomeEmptyState?
  /// "Hold a Mac to rename it, see its details or forget it.", once a Mac is paired.
  public var hint: String?
  /// The menu of each paired Mac's row.
  public var menu: MacRowMenuState
  /// The editor of a Mac's name and icon, while one is changed anywhere, which the home draws by the Mac's row when it
  /// is changed there.
  public var editor: MacEditorState?

  /// Creates the home.
  public init(
    title: String,
    add: HomeAction?,
    settings: String,
    openNow: OpenNowState?,
    heading: String?,
    macs: [HomeMacState],
    looking: String?,
    empty: HomeEmptyState?,
    hint: String?,
    menu: MacRowMenuState,
    editor: MacEditorState?
  ) {
    self.title = title
    self.add = add
    self.settings = settings
    self.openNow = openNow
    self.heading = heading
    self.macs = macs
    self.looking = looking
    self.empty = empty
    self.hint = hint
    self.menu = menu
    self.editor = editor
  }
}
