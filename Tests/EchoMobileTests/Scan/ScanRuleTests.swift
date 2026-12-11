import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMobile
@testable import EchoWire

struct ScanRuleTests {
  private let studioKey = KeyHash.sample("Studio")
  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "studio.local", key: studioKey, mayConnectHere: false)
  }

  // The line of a code whose invite holds these bytes after its version, key and secret, as a forged code could.
  private func line(version: UInt8 = Invite.version, rest: [UInt8]) -> String {
    let bytes = Data([version]) + studioKey.bytes + Data(repeating: 1, count: 16) + Data(rest)
    let base64 = bytes.base64EncodedString()
      .replacing("+", with: "-")
      .replacing("/", with: "_")
      .replacing("=", with: "")
    return "ECHO " + base64
  }

  // A name, a host and a route's bytes as an invite holds them.
  private func rest(host: String, route: [UInt8] = [0]) -> [UInt8] {
    [6] + Array("Studio".utf8) + [UInt8(host.utf8.count)] + Array(host.utf8) + route
  }

  @Test(
    "text that isn't an Echo code's is not Echo's, a link among them",
    arguments: [
      "", "hello", "https://echotail.net/pair?code=1", "echo://pair", "ECHO", "ECHO not a code", "WIFI:S:home;;",
    ]
  )
  func notEcho(_ text: String) {
    #expect(ScanRule.read(text, paired: [studio]) == .notEcho)
  }

  @Test("the forged lines read as a code's once their host and route are ones a dial may go to")
  func forgedReads() {
    let tailnet: [UInt8] = [1, TailnetRoute.Kind.ipv4.rawValue, 100, 100, 1, 2]
    guard case .pair(let invite) = ScanRule.read(line(rest: rest(host: "studio.local", route: tailnet)), paired: [])
    else {
      Issue.record("the line didn't read as a code")
      return
    }
    #expect(invite.host == "studio.local")
    #expect(invite.route?.address == "100.100.1.2")
  }

  @Test(
    "a code naming a host that isn't one label and .local is not Echo's, so no dial goes anywhere else",
    arguments: ["example.com", "studio.example.com", "office.studio.local", "10.0.0.1"]
  )
  func hostElsewhere(_ host: String) {
    #expect(ScanRule.read(line(rest: rest(host: host)), paired: []) == .notEcho)
  }

  @Test("a code naming a route outside the tailnet's ranges, or a name for one, is not Echo's")
  func routeElsewhere() {
    let outside: [UInt8] = [1, TailnetRoute.Kind.ipv4.rawValue, 8, 8, 8, 8]
    let name: [UInt8] = [1, TailnetRoute.Kind.name.rawValue, 11] + Array("example.com".utf8)
    for route in [outside, name] {
      #expect(ScanRule.read(line(rest: rest(host: "studio.local", route: route)), paired: []) == .notEcho)
    }
  }

  @Test("a code that says nowhere to dial is not Echo's")
  func nowhere() {
    #expect(ScanRule.read(line(rest: rest(host: "")), paired: []) == .notEcho)
  }

  @Test("a code of a newer version asks to update, and one of no version there ever was is not Echo's")
  func newer() {
    #expect(ScanRule.read(line(version: Invite.version + 1, rest: []), paired: []) == .newer)
    #expect(ScanRule.read(line(version: 0, rest: []), paired: []) == .notEcho)
  }

  @Test("a code for a paired Mac opens that Mac, carrying the code")
  func pairedOpens() {
    let invite = Invite.sample(for: studioKey, host: "office.local")
    #expect(ScanRule.read(invite.text, paired: [studio]) == .open(studio, invite))
  }

  @Test("a code for another key than the Mac paired at its host or route opens that Mac, whose own key is expected")
  func otherKey() throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 100, 1, 2]))
    let atRoute = PairedMac(name: "Desk", address: "100.100.1.2", key: .sample("Desk"), mayConnectHere: false)
    let forged = Invite.sample(for: .sample("someone else"), host: "Studio.local", route: route)
    #expect(ScanRule.read(forged.text, paired: [studio]) == .open(studio, forged))
    #expect(ScanRule.read(forged.text, paired: [atRoute]) == .open(atRoute, forged))
  }

  @Test("any other code pairs")
  func pairs() {
    let invite = Invite.sample(for: .sample("Desk"), host: "desk.local")
    #expect(ScanRule.read(invite.text, paired: [studio]) == .pair(invite))
  }
}
