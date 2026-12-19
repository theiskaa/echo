import EchoWire
import Foundation

extension Invite {
  private static let fixtureKey = Data(0..<32)
  private static let fixtureSecret = Data(32..<48)

  /// The invite of a Mac named Studio on a tailnet's IPv4 route, as most codes are; nil only if Invite turns it down.
  static var usualFixture: Invite? {
    guard let route = TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]) else {
      return nil
    }
    return Invite(key: fixtureKey, secret: fixtureSecret, name: "Studio", host: "studio.local", route: route)
  }

  /// The longest line a code holds: a host of 63 letters, an IPv6 route, and a name cut to fit.
  static var longestFixture: Invite? {
    let address: [UInt8] = [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34]
    let host = String(repeating: "a", count: 63) + ".local"
    let name = String(repeating: "Studio ", count: 30)
    guard let route = TailnetRoute(.ipv6, bytes: address) else {
      return nil
    }
    return Invite(key: fixtureKey, secret: fixtureSecret, name: name, host: host, route: route)
  }
}
