import EchoWire
import Foundation
import Testing

/// One invite and the two fixture files it must be: its bytes, and the line a code holds.
struct InviteFixture: Sendable, CustomTestStringConvertible {
  static let key = Data(0..<32)
  static let secret = Data(32..<48)
  static let longestHost = String(repeating: "a", count: 63) + ".local"

  static let all = [
    InviteFixture("invite", host: "studio.local") { TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]) },
    InviteFixture("invite-bare", host: nil) { nil },
    InviteFixture("invite-longest", name: "Studio’s MacBook Pro in the hall", host: longestHost) { try ipv6() },
  ]

  let name: String
  let invite: @Sendable () throws -> Invite

  var testDescription: String {
    name
  }

  private init(
    _ name: String,
    name macName: String = "Studio",
    host: String?,
    route: @escaping @Sendable () throws -> TailnetRoute?
  ) {
    self.name = name
    invite = {
      try #require(Invite(key: Self.key, secret: Self.secret, name: macName, host: host, route: try route()))
    }
  }

  static func ipv6() throws -> TailnetRoute {
    try #require(
      TailnetRoute(.ipv6, bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34])
    )
  }

  func file(_ kind: String) throws -> Data {
    let folder = try #require(Bundle.module.resourceURL)
      .appending(path: "Fixtures/invite")
    return try Data(contentsOf: folder.appending(path: "\(name).\(kind)"))
  }
}
