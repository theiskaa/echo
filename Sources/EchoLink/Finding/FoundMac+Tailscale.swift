import Foundation

extension FoundMac {
  /// The Macs in `tailscale status --json`, online first, then by name. A peer whose name isn't a host name is left
  /// out, as an advert's would be, and one whose online state isn't given counts as offline.
  ///
  /// - Parameter status: The command's output.
  /// - Returns: The Macs, or none when the output isn't a status.
  static func macs(inTailscaleStatus status: Data) -> [FoundMac] {
    let decoder = JSONDecoder()
    guard let peers = try? decoder.decode(TailscaleStatus.self, from: status).peers else {
      return []
    }
    return peers.values
      .filter { $0.system == "macOS" }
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
      .sorted { ($0.online == true ? 0 : 1, $0.name) < ($1.online == true ? 0 : 1, $1.name) }
  }
}
