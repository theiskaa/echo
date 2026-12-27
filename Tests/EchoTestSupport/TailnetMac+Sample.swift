import EchoWire
import Testing

extension TailnetMac {
  /// A Mac on a tailnet, for tests.
  ///
  /// - Parameters:
  ///   - name: Its name there.
  ///   - last: The last part of its address, after 100.64.0.
  /// - Returns: The Mac.
  /// - Throws: When a tailnet has no Mac of that name.
  package static func sample(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }
}
