/// The Macs sharing on the local network. A seam: the live one browses Bonjour for a moment, or on the first look
/// since launch until a moment after Local Network's alert is answered; tests give a list.
public struct Nearby: Sendable {
  /// Looks once: the Macs heard, and how the browse went.
  public var look: @Sendable () async -> NearbyLook

  /// Creates a neighbourhood from how to look.
  ///
  /// - Parameter look: Looks once.
  public init(look: @escaping @Sendable () async -> NearbyLook) {
    self.look = look
  }

  /// Creates a neighbourhood from how to list its Macs, whose browse is under way at once.
  ///
  /// - Parameter macs: Lists the Macs.
  public init(macs: @escaping @Sendable () async -> [FoundMac]) {
    self.init { NearbyLook(macs: await macs(), browse: .underWay(after: .zero)) }
  }
}
