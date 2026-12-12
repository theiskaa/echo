/// Everything the window draws on iOS: the Macs in its sidebar, each paired one's menu and the editor it opens, the
/// page beside them under a visit's bar, the shape of a visit's picture and what is over it, the keys row at its foot,
/// which of the two is in front while the window is one column wide, whether the list shows while it has room for
/// both, and Settings over them.
public struct MobileMainState: Equatable, Sendable {
  /// "Your Macs".
  public var macsHeading: String
  /// The Macs, in the panel's words.
  public var macs: [PanelMac]
  /// The row chosen, whose page shows.
  public var selected: SidebarItem?
  /// Whether no Mac is listed yet while a look is under way.
  public var isLooking: Bool
  /// "Looking for your Macs…".
  public var lookingTitle: String
  /// "Add a Mac…", under the Macs; nil until they are known, so the list doesn't open with it alone.
  public var add: String?
  /// The menu of each paired Mac's row.
  public var menu: MacRowMenuState
  /// The editor of a Mac's name and icon, while one is changed anywhere, which the sidebar draws beside the Mac's row
  /// when it is changed there.
  public var editor: MacEditorState?
  /// "Settings", the sidebar's gear.
  public var settingsTitle: String
  /// What shows beside the Macs.
  public var stage: MobileStageState
  /// The bar over a visit: the Mac's name, where it stands, the picture's controls and Disconnect; nil while no visit
  /// shows.
  public var bar: HeaderState?
  /// A visit's picture, its shape and what is over it; nil while no visit is under way.
  public var picture: MobilePictureState?
  /// Whether a visit's picture has the window: from its first picture until the visit ends or starts again, also
  /// while a lock or a reconnect stands in its place, as the Mac's card keeps it, but not while a page the person chose
  /// over it shows in its place.
  public var isOnStage: Bool
  /// Which is in front while the window is one column wide: the list of Macs, or the page beside it.
  public var front: MobileFront
  /// Whether the list of Macs shows while the window has room for both: the page alone while a visit's picture has the
  /// window, until the person brings the list back over it.
  public var columns: MobileColumns
  /// Settings, while open.
  public var settings: MobileSettingsState?
  /// The keys row at the foot of the picture, while it shows.
  public var keys: KeyRowState?
  /// The strip of typed text over the keys row, while this device holds text and the row would show with Always.
  public var strip: TypingStripState?
  /// What the window adds after the visit's controls in the bar's View menu; nil with no visit.
  public var windowItems: WindowItemsState?
  /// Help › Gestures, while open.
  public var gestures: GestureListState?
  /// The card the bar's saving mark opens, while open.
  public var savingCard: SavingCardState?
  /// The sheet that scans a Mac's code, while up.
  public var scan: ScanSheetState?
  /// How many codes were read and taken, so each is felt once.
  public var scanReads: Int

  /// Creates the state.
  public init(
    macsHeading: String,
    macs: [PanelMac],
    selected: SidebarItem?,
    isLooking: Bool,
    lookingTitle: String,
    add: String?,
    menu: MacRowMenuState,
    editor: MacEditorState?,
    settingsTitle: String,
    stage: MobileStageState,
    bar: HeaderState?,
    picture: MobilePictureState?,
    isOnStage: Bool,
    front: MobileFront,
    columns: MobileColumns,
    settings: MobileSettingsState?,
    keys: KeyRowState? = nil,
    strip: TypingStripState? = nil,
    windowItems: WindowItemsState? = nil,
    gestures: GestureListState? = nil,
    savingCard: SavingCardState? = nil,
    scan: ScanSheetState? = nil,
    scanReads: Int = 0
  ) {
    self.macsHeading = macsHeading
    self.macs = macs
    self.selected = selected
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.add = add
    self.menu = menu
    self.editor = editor
    self.settingsTitle = settingsTitle
    self.stage = stage
    self.bar = bar
    self.picture = picture
    self.isOnStage = isOnStage
    self.front = front
    self.columns = columns
    self.settings = settings
    self.keys = keys
    self.strip = strip
    self.windowItems = windowItems
    self.gestures = gestures
    self.savingCard = savingCard
    self.scan = scan
    self.scanReads = scanReads
  }
}
