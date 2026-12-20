/// One Mac on the shared Mac's tailnet: a name to show and an address in Tailscale's own ranges to ask, so a list can't
/// steer a viewer anywhere outside the tailnet. Never an address in Tailscale's 4via6 range, which reaches ordinary
/// IPv4 devices behind a subnet router rather than a device of the tailnet.
public struct TailnetMac: Sendable, Hashable {
  private static let longestName = 63
  private static let nameCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-".utf8)
  // fd7a:115c:a1e0:b1a::/64, where Tailscale maps the IPv4 networks behind subnet routers.
  private static let via6Prefix: [UInt8] = [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0, 0x0B, 0x1A]

  /// Its MagicDNS name's first label.
  public let name: String
  /// Its address in the tailnet; never a name.
  public let route: TailnetRoute

  /// Creates a Mac; nil for a name that isn't 1 to 63 ASCII letters, digits and `-`, or a route that is a name or in
  /// the 4via6 range.
  ///
  /// - Parameters:
  ///   - name: Its MagicDNS name's first label.
  ///   - route: Its address in the tailnet.
  public init?(name: String, route: TailnetRoute) {
    let bytes = Array(name.utf8)
    guard !bytes.isEmpty, bytes.count <= Self.longestName, bytes.allSatisfy(Self.nameCharacters.contains),
      route.kind != .name, !(route.kind == .ipv6 && route.bytes.starts(with: Self.via6Prefix))
    else {
      return nil
    }
    self.name = name
    self.route = route
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let name = try reader.text()
    guard let mac = TailnetMac(name: name, route: try TailnetRoute(from: &reader)) else {
      throw .unknownValue
    }
    self = mac
  }

  func write(to writer: inout ByteWriter) {
    writer.text(name)
    route.write(to: &writer)
  }
}
