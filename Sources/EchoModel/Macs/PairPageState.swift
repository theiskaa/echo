/// The card's page for the sidebar's "Pair…", and for no Mac listed yet: what to do on another Mac so it shows up here,
/// or the Macs found nearby that this one can pair with, and the code an iPhone or iPad scans. With no key to look
/// with, it only says why.
public struct PairPageState: Equatable, Sendable {
  /// "Pair a device to open", or "Pair a Device" once one is the person's, or while Echo can't tell.
  public var title: String
  /// What to do on the other Mac, or why Echo can't look for one: the page's line, or under the Macs once some are
  /// found.
  public var line: String
  /// "Open System Settings", while Local Network is off for Echo; nil otherwise.
  public var openSettings: String?
  /// Look Again; nil while no look can help.
  public var look: LookAgainState?
  /// The Macs nearby; nil while there are none.
  public var nearby: NearbyMacsState?
  /// The row that shows a code for an iPhone or iPad, turning sharing on first where it is off; nil without this Mac's
  /// key, which that needs.
  public var code: PairCodeRowState?
  /// Whether the person asked for the page, by ⌘N or its row, so VoiceOver goes to its title: not as the arrows go
  /// through its row, which leaves VoiceOver in the list, nor while it shows for want of any Mac.
  public var isAsked: Bool

  /// Whether ``openSettings`` is the one thing to do, drawn blue: while no Mac found can be paired with.
  public var settingsIsMain: Bool {
    openSettings != nil && nearby?.main == nil
  }

  /// Creates the page.
  public init(
    title: String,
    line: String,
    openSettings: String? = nil,
    look: LookAgainState? = nil,
    nearby: NearbyMacsState? = nil,
    code: PairCodeRowState? = nil,
    isAsked: Bool = false
  ) {
    self.title = title
    self.line = line
    self.openSettings = openSettings
    self.look = look
    self.nearby = nearby
    self.code = code
    self.isAsked = isAsked
  }
}
