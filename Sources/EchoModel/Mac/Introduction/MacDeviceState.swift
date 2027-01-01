/// One of the person's other Macs on the introduction's last page.
public struct MacDeviceState: Equatable, Sendable, Identifiable {
  /// What its row ends in.
  public enum End: Equatable, Sendable {
    /// Pair, which rests while the Mac's ``NearbyMacState/canPair`` is false.
    case pair
    /// That it is paired, with a tick: this Mac opens it.
    case paired
    /// Nothing: it may open this Mac, but isn't there now to be paired with.
    case none
  }

  /// The Mac, and what Pair sends.
  public var mac: NearbyMacState
  /// What its row ends in.
  public var end: End
  /// Whether its Pair is the page's main button, in the accent colour and pressed by Return.
  public var isMain: Bool

  /// Its identity in lists.
  public var id: String {
    mac.id
  }

  /// Creates the row.
  public init(mac: NearbyMacState, end: End, isMain: Bool = false) {
    self.mac = mac
    self.end = end
    self.isMain = isMain
  }
}
