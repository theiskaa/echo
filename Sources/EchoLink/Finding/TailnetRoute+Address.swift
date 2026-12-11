import EchoWire
import Foundation
import Network

extension TailnetRoute {
  /// The route as text: an address written as usual, a name as it is.
  public var address: String {
    switch kind {
    case .name:
      String(decoding: bytes, as: UTF8.self)
    case .ipv4:
      bytes.map(String.init)
        .joined(separator: ".")
    case .ipv6:
      stride(from: 0, to: bytes.count, by: 2)
        .map { String(UInt16(bytes[$0]) << 8 | UInt16(bytes[$0 + 1]), radix: 16) }
        .joined(separator: ":")
    }
  }

  /// Whether `address` is this route: an address by its bytes, so an IPv6 address written short is one too, and a name
  /// whatever its case.
  ///
  /// - Parameter address: A host name or address.
  /// - Returns: Whether it is this route.
  public func matches(_ address: String) -> Bool {
    switch kind {
    case .name:
      let name = String(decoding: bytes, as: UTF8.self)
      return name.lowercased() == address.lowercased()
    case .ipv4:
      return IPv4Address(address)?.rawValue == Data(bytes)
    case .ipv6:
      return IPv6Address(address)?.rawValue == Data(bytes)
    }
  }
}
