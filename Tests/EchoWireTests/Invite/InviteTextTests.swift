import EchoWire
import Foundation
import Testing

struct InviteTextTests {
  private let key = InviteFixture.key
  private let secret = InviteFixture.secret

  @Test("an invite's line is exactly its fixture's text and reads back from it", arguments: InviteFixture.all)
  func fixture(_ fixture: InviteFixture) throws {
    let invite = try fixture.invite()
    let text = String(decoding: try fixture.file("txt"), as: UTF8.self)
    #expect(invite.text == text)
    #expect(try Invite(text: text) == invite)
  }

  @Test("the line is ECHO, a space and base64url with no padding: it holds no colon, so nothing reads it as a link")
  func line() throws {
    // Bytes that the usual base64 writes with +, / and padding.
    let key = Data(repeating: 0xFB, count: 32)
    let invite = try #require(
      Invite(key: key, secret: Data(repeating: 0xFF, count: 16), name: "S", host: nil, route: nil)
    )
    let text = invite.text
    let allowed = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
    let afterPrefix = text.dropFirst(5)
    #expect(text.hasPrefix("ECHO "))
    #expect(afterPrefix.allSatisfy(allowed.contains))
    #expect(text.contains("-") && text.contains("_"))
    #expect(URL(string: text)?.scheme == nil)
    #expect(try Invite(text: text) == invite)
  }

  @Test("the longest host and an IPv6 route still fit the 213 bytes a code of version 10 at level M holds")
  func fits() throws {
    let long = String(repeating: "Studio ", count: 30)
    let invite = try #require(
      Invite(key: key, secret: secret, name: long, host: InviteFixture.longestHost, route: try InviteFixture.ipv6())
    )
    #expect(invite.text.utf8.count == Invite.longestText)
    #expect(invite.name == "Studio Studio Stud")
    #expect(invite.host == InviteFixture.longestHost)
    #expect(invite.route == (try InviteFixture.ipv6()))
  }

  @Test("the name is cut at a character boundary to fit, never inside an emoji, and is kept whole when there is room")
  func nameCut() throws {
    let flags = String(repeating: "🇬🇪", count: 5)
    let tight = try #require(
      Invite(key: key, secret: secret, name: flags, host: InviteFixture.longestHost, route: try InviteFixture.ipv6())
    )
    #expect(tight.name == "🇬🇪🇬🇪")
    let roomy = try #require(Invite(key: key, secret: secret, name: flags, host: "studio.local", route: nil))
    #expect(roomy.name == flags)
  }

  @Test(
    "text that isn't an Echo code's line is no invite: a link, another prefix, the usual base64, or a longer line",
    arguments: [
      "", "ECHO", "https://echotail.net/pair?code=AQAB", "echo://pair/AQAB", "WIFI:S:Studio;T:WPA;P:secret;;",
      "echo AQAB", "ECHOAQAB", "ECHO AQ+B", "ECHO AQ/B", "ECHO AQAB=", "ECHO AQ AB", "ECHO AQAB\n", "ECHO A",
      "ECHO " + String(repeating: "A", count: 209),
    ]
  )
  func notEcho(_ text: String) {
    #expect(throws: WireError.notEcho) {
      try Invite(text: text)
    }
  }

  @Test("a line whose bytes aren't an invite doesn't read, and one of a newer version says so")
  func otherBytes() {
    #expect(throws: WireError.truncated) {
      try Invite(text: "ECHO AQAB")
    }
    #expect(throws: WireError.otherVersion(2)) {
      try Invite(text: "ECHO AgAB")
    }
  }
}
