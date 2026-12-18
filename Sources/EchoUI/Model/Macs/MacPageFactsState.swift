/// What a Mac opened from this device says under Open on its page, as one group: when it was last opened, and where
/// it is reached.
public struct MacPageFactsState: Equatable, Sendable {
  /// "Last opened".
  public var lastOpened: String
  /// "Today at 15:39", "Yesterday", "Tuesday", "3 Dec" or "Not yet".
  public var opened: String
  /// "Address".
  public var address: String
  /// Where the Mac is reached, such as "studio.local".
  public var reachedAt: String

  /// Creates the facts.
  public init(lastOpened: String, opened: String, address: String, reachedAt: String) {
    self.lastOpened = lastOpened
    self.opened = opened
    self.address = address
    self.reachedAt = reachedAt
  }
}
