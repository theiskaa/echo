/// What stands on Devices while nothing is paired: that nothing is, how a device gets there, and a way to start.
public struct NoDevicesState: Equatable, Sendable {
  /// "No devices yet".
  public var title: String
  /// How a device gets here.
  public var detail: String
  /// "Pair iPhone or iPad…", which shows the code one scans.
  public var pair: String
  /// Whether that can be pressed now: not while an update hands sharing over.
  public var isEnabled: Bool

  /// Creates the state.
  public init(title: String, detail: String, pair: String, isEnabled: Bool) {
    self.title = title
    self.detail = detail
    self.pair = pair
    self.isEnabled = isEnabled
  }
}
