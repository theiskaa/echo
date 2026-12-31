/// Everything the window draws on iOS: the home with its Macs, the row chosen there, the page beside them under a
/// visit's bar, the shape of a visit's picture and what is over it, the keys row at its foot, which of the two is in
/// front while the window is one column wide, whether the list shows while it has room for both, Settings over them,
/// and the introduction over the whole window until it is over.
public struct MobileMainState: Equatable, Sendable {
  /// The home: the list of Macs, with its title and its bar's buttons.
  public var home: HomeState
  /// The row chosen, whose page shows; nil for none, as while a visit shows whose Mac's row is gone.
  public var selected: SidebarItem?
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
  /// A visit's picture in full screen, while it is; nil on the ordinary page.
  public var fullScreen: FullScreenSidesState?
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
  /// The command palette, while open.
  public var palette: PaletteState?
  /// The introduction's page, over the whole window; nil once it is over.
  public var introduction: MobileIntroductionState?

  /// Creates the state.
  public init(
    home: HomeState,
    selected: SidebarItem?,
    stage: MobileStageState,
    bar: HeaderState?,
    picture: MobilePictureState?,
    isOnStage: Bool,
    front: MobileFront,
    columns: MobileColumns,
    fullScreen: FullScreenSidesState? = nil,
    settings: MobileSettingsState?,
    keys: KeyRowState? = nil,
    strip: TypingStripState? = nil,
    windowItems: WindowItemsState? = nil,
    gestures: GestureListState? = nil,
    savingCard: SavingCardState? = nil,
    scan: ScanSheetState? = nil,
    palette: PaletteState? = nil,
    introduction: MobileIntroductionState? = nil
  ) {
    self.home = home
    self.selected = selected
    self.stage = stage
    self.bar = bar
    self.picture = picture
    self.isOnStage = isOnStage
    self.front = front
    self.columns = columns
    self.fullScreen = fullScreen
    self.settings = settings
    self.keys = keys
    self.strip = strip
    self.windowItems = windowItems
    self.gestures = gestures
    self.savingCard = savingCard
    self.scan = scan
    self.palette = palette
    self.introduction = introduction
  }
}
