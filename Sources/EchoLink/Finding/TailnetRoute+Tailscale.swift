import EchoWire
import Network

extension TailnetRoute {
  /// This Mac's own routes in a status: its MagicDNS name without the trailing dot, then its tailnet addresses; never
  /// another device's. One that isn't a route Echo sends, such as an address outside Tailscale's own ranges, is left
  /// out.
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

  /// An address as a route: nil for one that isn't an address, or is outside Tailscale's own ranges. An IPv4 address
  /// written as IPv6 is taken as the IPv4 one, so it can't pass for an address outside them.
  ///
  /// - Parameter address: An IPv4 or IPv6 address, written as usual.
  /// - Returns: The route, or nil.
  package static func address(_ address: String) -> TailnetRoute? {
    guard let bytes = bytes(of: address) else {
      return nil
    }
    return TailnetRoute(bytes.count == 4 ? .ipv4 : .ipv6, bytes: Array(bytes))
  }

  /// Whether the route may be dialled as a tailnet device's own: an address in Tailscale's ranges outside its 4via6
  /// range, as a list of the tailnet's Macs carries, or a name that isn't an address written out, as a MagicDNS name
  /// never is. A shared Mac's routes are kept and dialled only if so, so no address among them leads outside the
  /// tailnet. A name passes whatever it names, and like every route is dialled expecting only that Mac's pinned key.
  package var isTailnetDestination: Bool {
    guard kind == .name else {
      return TailnetMac(name: "route", route: self) != nil
    }
    let name = String(decoding: bytes, as: UTF8.self)
    let numeric = name.allSatisfy { $0.isNumber || $0 == "." }
    return !numeric && Self.bytes(of: name) == nil
  }
}
