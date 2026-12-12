import EchoWire

extension TailnetMac {
  /// The Macs in a status that a viewer of this Mac may be told of: the macOS devices signed in as this Mac's own
  /// Tailscale user, never another user's, never a tagged one, which belongs to the tailnet rather than to the person
  /// who made it, and never this Mac; online first, then by name, at most ``TailnetMacs/most``. Each is named by its
  /// MagicDNS name's first label and reached at its first address in Tailscale's ranges outside 4via6; one without
  /// either is left out. A status that doesn't say which person this Mac is signed in as, as for a tagged Mac or user
  /// 0, names none.
  ///
  /// - Parameter status: The status read.
  /// - Returns: The Macs.
  static func macs(in status: TailscaleStatus) -> [TailnetMac] {
    guard let own = status.own, let owner = own.personalOwner else {
      return []
    }
    let ownAddresses = Set(own.addresses ?? [])
    let peers = status.peers ?? [:]
    let listed = peers.values
      .filter { peer in
        peer.system == "macOS" && peer.personalOwner == owner && peer.dnsName != own.dnsName
          && ownAddresses.isDisjoint(with: peer.addresses ?? [])
      }
      .compactMap { peer -> (mac: TailnetMac, online: Bool)? in
        let label = peer.dnsName?
          .split(separator: ".")
          .first
        let macs = (peer.addresses ?? []).lazy
          .compactMap(TailnetRoute.address)
          .compactMap { route in label.flatMap { TailnetMac(name: String($0), route: route) } }
        guard let mac = macs.first else {
          return nil
        }
        return (mac, peer.online ?? false)
      }
      .sorted { ($0.online ? 0 : 1, $0.mac.name) < ($1.online ? 0 : 1, $1.mac.name) }
    return listed.prefix(TailnetMacs.most)
      .map(\.mac)
  }
}
