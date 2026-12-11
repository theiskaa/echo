/// The Macs sharing on the local network. A seam: the live one browses Bonjour for a moment, or on the first look
/// since launch until a moment after Local Network's alert is answered; tests give a list.
public struct Nearby: Sendable {
  /// The Macs found.
  public var macs: @Sendable () async -> [FoundMac]

  /// Creates a neighbourhood from how to list its Macs.
  ///
  /// - Parameter macs: Lists the Macs.
  public init(macs: @escaping @Sendable () async -> [FoundMac]) {
    self.macs = macs
  }
}
