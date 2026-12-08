/// One way into the tailnet to the shared Mac: its MagicDNS name, or one of its addresses in Tailscale's own ranges, so
/// a route can't steer a viewer anywhere outside the tailnet.
public struct Route: Sendable, Hashable {
  /// What a route is.
  public enum Kind: UInt8, Sendable {
    /// A host name.
    case name = 1
    /// An IPv4 address in 100.64.0.0/10.
    case ipv4 = 2
    /// An IPv6 address in fd7a:115c:a1e0::/48.
    case ipv6 = 3
  }

  private static let longestName = 253
  private static let nameCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.".utf8)
  private static let ipv6Prefix: [UInt8] = [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0]

  /// A name, or an address.
  public let kind: Kind
  /// A name's ASCII, or an address's bytes in network order.
  public let bytes: [UInt8]

  /// Creates a route; nil for a name that isn't a host name of 1 to 253 bytes without a dot at either end, or an
  /// address of the wrong length or outside Tailscale's ranges.
  ///
  /// - Parameters:
  ///   - kind: A name, or an address.
  ///   - bytes: A name's ASCII, or an address's bytes in network order.
  public init?(_ kind: Kind, bytes: [UInt8]) {
    guard Self.isAllowed(kind, bytes) else {
      return nil
    }
    self.kind = kind
    self.bytes = bytes
  }

  init(from reader: inout ByteReader) throws(WireError) {
    guard let kind = Kind(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    let length =
      switch kind {
      case .name: Int(try reader.u8())
      case .ipv4: 4
      case .ipv6: 16
      }
    let bytes = Array(try reader.bytes(length))
    guard Self.isAllowed(kind, bytes) else {
      throw .unknownValue
    }
    self.kind = kind
    self.bytes = bytes
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(kind.rawValue)
    if kind == .name {
      writer.u8(UInt8(bytes.count))
    }
    for byte in bytes {
      writer.u8(byte)
    }
  }

  private static func isAllowed(_ kind: Kind, _ bytes: [UInt8]) -> Bool {
    switch kind {
    case .name:
      !bytes.isEmpty && bytes.count <= longestName && bytes.first != UInt8(ascii: ".")
        && bytes.last != UInt8(ascii: ".") && bytes.allSatisfy(nameCharacters.contains)
    case .ipv4:
      bytes.count == 4 && bytes[0] == 100 && bytes[1] & 0xC0 == 0x40
    case .ipv6:
      bytes.count == 16 && bytes.starts(with: ipv6Prefix)
    }
  }
}
