import EchoWire
import Foundation
import Network

extension Route {
  /// This Mac's own routes in `tailscale status --json`: its MagicDNS name without the trailing dot, then its tailnet
  /// addresses; never another device's. One that isn't a route Echo sends, such as an address outside Tailscale's own
  /// ranges, is left out.
  ///
  /// - Parameter status: The command's output.
  /// - Returns: The routes, or none when the output isn't a status or names no route.
  static func routes(inTailscaleStatus status: Data) -> [Route] {
    let decoder = JSONDecoder()
    guard let own = try? decoder.decode(TailscaleStatus.self, from: status).own else {
      return []
    }
    let name = own.dnsName.map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }
    let named = name.flatMap { Route(.name, bytes: Array($0.utf8)) }
    let addresses = own.addresses ?? []
    let addressed = addresses.compactMap { address in
      if let ipv4 = IPv4Address(address) {
        return Route(.ipv4, bytes: Array(ipv4.rawValue))
      }
      guard let ipv6 = IPv6Address(address) else {
        return nil
      }
      return Route(.ipv6, bytes: Array(ipv6.rawValue))
    }
    return [named].compactMap(\.self) + addressed
  }
}
