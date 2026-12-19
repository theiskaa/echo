import Foundation
import Network

/// Where a connection came from, as the shared Mac's door counts it: an IPv4 address whole, an IPv6 one by its /64,
/// as one device can take any address in its network's /64, and an IPv4 address written as IPv6 as the IPv4 one.
/// So devices that share a /64 share one count, as all link-local addresses do.
struct DoorAddress: Hashable, Sendable {
  private let bytes: Data

  /// The address a connection's path names, if it names one.
  ///
  /// - Parameter endpoint: The other end, as Network names it.
  init?(_ endpoint: NWEndpoint?) {
    guard case .hostPort(let host, _) = endpoint else {
      return nil
    }
    self.init(host)
  }

  /// The address a host has.
  ///
  /// - Parameter host: The host.
  init(_ host: NWEndpoint.Host) {
    switch host {
    case .ipv4(let address):
      bytes = address.rawValue
    case .ipv6(let address):
      bytes = address.asIPv4?.rawValue ?? address.rawValue.prefix(8)
    default:
      bytes = Data(host.debugDescription.utf8)
    }
  }
}
