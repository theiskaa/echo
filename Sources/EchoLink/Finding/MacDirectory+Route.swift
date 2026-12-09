extension MacDirectory {
  /// Where the Mac at `address` was found in the last look: on the tailnet before the local network, as a Mac on both
  /// is reached over the tailnet, and so are any of a paired Mac's routes and a MagicDNS name.
  ///
  /// - Parameter address: The Mac's address.
  /// - Returns: The route, or nil for a Mac not found now, such as a paired Mac away with no route.
  public func route(to address: String) -> MacRoute? {
    let isRoute = paired.contains { $0.routes.contains { $0.matches(address) } }
    let isMagicDNS = address.lowercased()
      .hasSuffix(".ts.net")
    if onTailnet.contains(where: { $0.address == address }) || isRoute || isMagicDNS {
      return .tailnet
    }
    if onNetwork.contains(where: { $0.address == address }) {
      return .network
    }
    return nil
  }
}
