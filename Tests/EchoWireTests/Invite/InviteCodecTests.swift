import Foundation
import Testing

@testable import EchoWire

struct InviteCodecTests {
  private let key = InviteFixture.key
  private let secret = InviteFixture.secret
  // The bytes before the name: the version, the key and the secret.
  private var start: Data {
    Data([1]) + key + secret
  }

  @Test("an invite is exactly its fixture's bytes and reads back from them", arguments: InviteFixture.all)
  func fixture(_ fixture: InviteFixture) throws {
    let invite = try fixture.invite()
    let bytes = try fixture.file("bin")
    #expect(invite.encoded == bytes)
    #expect(try Invite(decoding: bytes) == invite)
  }

  @Test("an invite of another version is read only as far as its version, so a newer one can be told apart")
  func otherVersion() {
    #expect(throws: WireError.otherVersion(2)) {
      try Invite(decoding: Data([2, 0xFF]))
    }
  }

  @Test("a key that isn't 32 bytes, or a secret that isn't 16, can't be made")
  func sizes() {
    #expect(Invite(key: key, secret: secret, name: "Studio", host: nil, route: nil) != nil)
    #expect(Invite(key: key.dropLast(), secret: secret, name: "Studio", host: nil, route: nil) == nil)
    #expect(Invite(key: key + [0], secret: secret, name: "Studio", host: nil, route: nil) == nil)
    #expect(Invite(key: key, secret: secret.dropLast(), name: "Studio", host: nil, route: nil) == nil)
    #expect(Invite(key: key, secret: secret + [0], name: "Studio", host: nil, route: nil) == nil)
  }

  @Test(
    "a host that isn't one label and .local can't be made or read, so a code never names a host anywhere else",
    arguments: [
      "studio.example.com", "studio", ".local", "office.studio.local", "studio.local.", "-studio.local",
      "studio-.local", "stu dio.local", "studio.LOCAL", "stüdio.local", String(repeating: "a", count: 64) + ".local",
    ]
  )
  func hostElsewhere(_ host: String) {
    #expect(Invite(key: key, secret: secret, name: "Studio", host: host, route: nil) == nil)
    let bytes = start + [0, UInt8(host.utf8.count)] + Data(host.utf8) + [0]
    #expect(throws: WireError.unknownValue) {
      try Invite(decoding: bytes)
    }
  }

  @Test("a host of one label and .local is taken, hyphens and capitals inside it too")
  func hostHere() {
    for host in ["Studio.local", "studio-2.local", "a.local", InviteFixture.longestHost] {
      #expect(Invite(key: key, secret: secret, name: "Studio", host: host, route: nil)?.host == host)
    }
  }

  @Test("a route that is a name can't be made or read: a code names only an address in the tailnet")
  func routeName() throws {
    let name = try #require(TailnetRoute(.name, bytes: Array("studio.tail1234.ts.net".utf8)))
    #expect(Invite(key: key, secret: secret, name: "Studio", host: nil, route: name) == nil)
    let bytes = start + [0, 0, 1, 1, UInt8(name.bytes.count)] + name.bytes
    #expect(throws: WireError.unknownValue) {
      try Invite(decoding: bytes)
    }
  }

  @Test("a route outside Tailscale's ranges, or a second route, is refused when read")
  func routeElsewhere() {
    #expect(throws: WireError.unknownValue) {
      try Invite(decoding: start + [0, 0, 1, 2, 192, 168, 1, 20])
    }
    #expect(throws: WireError.unknownValue) {
      try Invite(decoding: start + [0, 0, 2, 2, 100, 101, 102, 103, 2, 100, 101, 102, 104])
    }
  }

  @Test("an invite that ends early, or has bytes left over, is refused")
  func length() throws {
    let bytes = try InviteFixture.all[0].file("bin")
    #expect(throws: WireError.truncated) {
      try Invite(decoding: bytes.dropLast())
    }
    #expect(throws: WireError.leftover(1)) {
      try Invite(decoding: bytes + [0])
    }
  }
}
