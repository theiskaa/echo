import EchoWire
import Foundation
import Network

extension TailnetRoute {
  /// This Mac's own routes in `tailscale status --json`: its MagicDNS name without the trailing dot, then its tailnet
  /// addresses; never another device's. One that isn't a route Echo sends, such as an address outside Tailscale's own
  /// ranges, is left out.
  ///
  /// - Parameter status: The command's output.
  /// - Returns: The routes, none when the status names no route, or nil when the output isn't a status.
  static func routes(inTailscaleStatus status: Data) -> [TailnetRoute]? {
    let decoder = JSONDecoder()
    guard let status = try? decoder.decode(TailscaleStatus.self, from: status) else {
      return nil
    }
    guard let own = status.own else {
      return []
    }
    let name = own.dnsName.map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }
    let named = name.flatMap { TailnetRoute(.name, bytes: Array($0.utf8)) }
    let addresses = own.addresses ?? []
    let addressed = addresses.compactMap { address in
      if let ipv4 = IPv4Address(address) {
        return TailnetRoute(.ipv4, bytes: Array(ipv4.rawValue))
      }
      guard let ipv6 = IPv6Address(address) else {
        return nil
      }
      return TailnetRoute(.ipv6, bytes: Array(ipv6.rawValue))
    }
    return [named].compactMap(\.self) + addressed
  }
}
