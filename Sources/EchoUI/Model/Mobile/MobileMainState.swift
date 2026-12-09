/// Everything the iPad's window draws: the Macs in its sidebar, the page beside them under a visit's bar, which of the
/// two is in front while the window is one column wide, and Settings over them.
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
  /// "Add a Mac…".
  public var add: String
  /// "Settings", the sidebar's gear.
  public var settingsTitle: String
  /// What shows beside the Macs.
  public var stage: MobileStageState
  /// The bar over a visit: the Mac's name, where it stands and Disconnect; nil while no visit shows.
  public var bar: HeaderState?
  /// Which is in front while the window is one column wide: the list of Macs, or the page beside it.
  public var front: MobileFront
  /// Settings, while open.
  public var settings: MobileSettingsState?

  /// Creates the state.
  public init(
    macsHeading: String,
    macs: [PanelMac],
    selected: SidebarItem?,
    isLooking: Bool,
    lookingTitle: String,
    add: String,
    settingsTitle: String,
    stage: MobileStageState,
    bar: HeaderState?,
    front: MobileFront,
    settings: MobileSettingsState?
  ) {
    self.macsHeading = macsHeading
    self.macs = macs
    self.selected = selected
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.add = add
    self.settingsTitle = settingsTitle
    self.stage = stage
    self.bar = bar
    self.front = front
    self.settings = settings
  }
}
