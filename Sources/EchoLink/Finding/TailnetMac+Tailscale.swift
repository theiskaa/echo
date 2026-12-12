import EchoWire

extension TailnetMac {
  /// The Macs in a status that a viewer of this Mac may be told of: the macOS devices signed in as this Mac's own
  /// Tailscale user, never another user's and never this Mac, online first, then by name, at most
  /// ``TailnetMacs/most``. Each is named by its MagicDNS name's first label and reached at its first address in
  /// Tailscale's ranges; one without either is left out. A status that doesn't say who this Mac is signed in as names
  /// none.
  ///
  /// - Parameter status: The status read.
  /// - Returns: The Macs.
  static func macs(in status: TailscaleStatus) -> [TailnetMac] {
    guard let own = status.own, let owner = own.owner else {
      return []
    }
    let ownAddresses = Set(own.addresses ?? [])
    let peers = status.peers ?? [:]
    let listed = peers.values
      .filter { peer in
        peer.system == "macOS" && peer.owner == owner && peer.dnsName != own.dnsName
          && ownAddresses.isDisjoint(with: peer.addresses ?? [])
      }
      .compactMap { peer -> (mac: TailnetMac, online: Bool)? in
        let label = peer.dnsName?
          .split(separator: ".")
          .first
        let route = (peer.addresses ?? []).lazy
          .compactMap(TailnetRoute.address)
          .first
        guard let label, let route, let mac = TailnetMac(name: String(label), route: route) else {
          return nil
        }
        return (mac, peer.online ?? false)
      }
      .sorted { ($0.online ? 0 : 1, $0.mac.name) < ($1.online ? 0 : 1, $1.mac.name) }
    return listed.prefix(TailnetMacs.most)
      .map(\.mac)
  }
}
