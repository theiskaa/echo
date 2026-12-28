import EchoLink

extension Nearby {
  /// Creates a neighbourhood from how to list its Macs, whose browse is under way at once.
  ///
  /// - Parameter macs: Lists the Macs.
  package init(macs: @escaping @Sendable () async -> [FoundMac]) {
    self.init { NearbyLook(macs: await macs(), browse: .underWay(after: .zero)) }
  }
}
