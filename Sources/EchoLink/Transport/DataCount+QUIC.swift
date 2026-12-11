import EchoWire
import Network

extension DataCount.Route {
  /// The way to the other end of a connection: IPv6 or not, and inside Tailscale's tunnel when its address is in
  /// Tailscale's ranges. An IPv4 address that Network gives as IPv6 is taken as IPv4, and an end it gives as no
  /// address at all as the local network's.
  ///
  /// - Parameter endpoint: The connection's other end, as its path gives it.
  init(_ endpoint: NWEndpoint?) {
    switch endpoint {
    case .hostPort(.ipv4(let address), _):
      self.init(address)
    case .hostPort(.ipv6(let address), _):
      if let mapped = address.asIPv4 {
        self.init(mapped)
      } else {
        self.init(ipv6: true, tailnet: TailnetRoute(.ipv6, bytes: Array(address.rawValue)) != nil)
      }
    default:
      self = .lan
    }
  }

  private init(_ address: IPv4Address) {
    self.init(ipv6: false, tailnet: TailnetRoute(.ipv4, bytes: Array(address.rawValue)) != nil)
  }
}
