/// Everything the iPad's window draws: the Macs in its sidebar, and the page beside them.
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
  /// What shows beside the Macs.
  public var stage: MobileStageState

  /// Creates the state.
  public init(
    macsHeading: String,
    macs: [PanelMac],
    selected: SidebarItem?,
    isLooking: Bool,
    lookingTitle: String,
    add: String,
    stage: MobileStageState
  ) {
    self.macsHeading = macsHeading
    self.macs = macs
    self.selected = selected
    self.isLooking = isLooking
    self.lookingTitle = lookingTitle
    self.add = add
    self.stage = stage
  }
}
