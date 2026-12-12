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

  /// Whether `address` is this route: an address by its bytes, so an IPv6 address written short, or an IPv4 one written
  /// as IPv6, is one too, and a name whatever its case.
  ///
  /// - Parameter address: A host name or address.
  /// - Returns: Whether it is this route.
  public func matches(_ address: String) -> Bool {
    switch kind {
    case .name:
      let name = String(decoding: bytes, as: UTF8.self)
      return name.lowercased() == address.lowercased()
    case .ipv4, .ipv6:
      return Self.bytes(of: address) == Data(bytes)
    }
  }

  /// Whether two host names or addresses name one host: addresses by their bytes, names whatever their case.
  ///
  /// - Parameters:
  ///   - one: A host name or address.
  ///   - other: Another.
  /// - Returns: Whether they are one.
  public static func isSame(_ one: String, _ other: String) -> Bool {
    guard let oneBytes = bytes(of: one), let otherBytes = bytes(of: other) else {
      return one.lowercased() == other.lowercased()
    }
    return oneBytes == otherBytes
  }

  /// An address's bytes: four for an IPv4 address, also one written as IPv6 (::ffff:a.b.c.d), else sixteen; nil for a
  /// name.
  ///
  /// - Parameter address: A host name or address.
  /// - Returns: The bytes, or nil.
  static func bytes(of address: String) -> Data? {
    if let ipv4 = IPv4Address(address) {
      return ipv4.rawValue
    }
    guard let ipv6 = IPv6Address(address) else {
      return nil
    }
    guard ipv6.isIPv4Mapped, let ipv4 = ipv6.asIPv4 else {
      return ipv6.rawValue
    }
    return ipv4.rawValue
  }
}
