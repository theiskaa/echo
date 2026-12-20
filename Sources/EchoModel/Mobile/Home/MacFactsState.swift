/// What a paired Mac's page on iOS says under Open: when it was last opened from this device, its address, and how
/// fingers point on it, the same choice as on its page in Settings.
public struct MacFactsState: Equatable, Sendable {
  /// The Mac's id in Settings, which Pointing's choice sends.
  public var id: String
  /// "Last opened".
  public var lastOpened: String
  /// "Today at 15:39", "Yesterday", "Tuesday", "3 Dec" or "Not yet".
  public var opened: String
  /// "Address".
  public var address: String
  /// Where the Mac is reached, such as "studio.example.ts.net".
  public var reachedAt: String
  /// Pointing's menu: Default, Trackpad or Touch.
  public var pointing: MenuRowState

  /// Creates the facts.
  public init(
    id: String,
    lastOpened: String,
    opened: String,
    address: String,
    reachedAt: String,
    pointing: MenuRowState
  ) {
    self.id = id
    self.lastOpened = lastOpened
    self.opened = opened
    self.address = address
    self.reachedAt = reachedAt
    self.pointing = pointing
  }
}
