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
    let decoded = try? decoder.decode(TailscaleStatus.self, from: status)
    return decoded.map(routes(in:))
  }

  /// This Mac's own routes in a status, as ``routes(inTailscaleStatus:)`` says.
  ///
  /// - Parameter status: The status read.
  /// - Returns: The routes, none when the status names no route.
  static func routes(in status: TailscaleStatus) -> [TailnetRoute] {
    guard let own = status.own else {
      return []
    }
    let name = own.dnsName.map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }
    let named = name.flatMap { TailnetRoute(.name, bytes: Array($0.utf8)) }
    let addresses = own.addresses ?? []
    return [named].compactMap(\.self) + addresses.compactMap(address)
  }

  /// An address as a route: nil for one that isn't an address, or is outside Tailscale's own ranges.
  ///
  /// - Parameter address: An IPv4 or IPv6 address, written as usual.
  /// - Returns: The route, or nil.
  package static func address(_ address: String) -> TailnetRoute? {
    if let ipv4 = IPv4Address(address) {
      return TailnetRoute(.ipv4, bytes: Array(ipv4.rawValue))
    }
    guard let ipv6 = IPv6Address(address) else {
      return nil
    }
    return TailnetRoute(.ipv6, bytes: Array(ipv6.rawValue))
  }
}
