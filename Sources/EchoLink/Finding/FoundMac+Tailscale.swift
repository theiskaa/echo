import Foundation

extension FoundMac {
  /// The computers in `tailscale status --json` that may be shared, Macs first, then online, then by name. A peer
  /// whose name isn't a host name is left out, as an advert's would be, and one whose online state isn't given counts
  /// as offline.
  ///
  /// - Parameter status: The command's output.
  /// - Returns: The computers, or none when the output isn't a status.
  static func macs(inTailscaleStatus status: Data) -> [FoundMac] {
    guard let peers = TailscaleStatus.read(status)?.peers else {
      return []
    }
    return peers.values
      .filter(\.mayShare)
      .sorted { ($0.rank, $0.dnsName ?? "") < ($1.rank, $1.dnsName ?? "") }
      .compactMap { peer in
        guard let dnsName = peer.dnsName,
          let address = host(dnsName.hasSuffix(".") ? String(dnsName.dropLast()) : dnsName)
        else {
          return nil
        }
        let name = address.split(separator: ".")
          .first
          .map(String.init)
        return FoundMac(name: name ?? address, address: address, online: peer.online ?? false)
      }
  }
}
