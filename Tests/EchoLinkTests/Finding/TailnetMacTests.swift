import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct TailnetMacTests {
  private func status(_ peers: [String], user: Int = 7, tags: String = "[]") -> TailscaleStatus? {
    let json = """
      {"Self": {"DNSName": "home.example.ts.net.", "OS": "macOS", "UserID": \(user), "Online": true, "Tags": \(tags),
                "TailscaleIPs": ["100.64.0.1", "fd7a:115c:a1e0::1"]},
       "Peer": {\(keyed(peers))}}
      """
    let decoder = JSONDecoder()
    return try? decoder.decode(TailscaleStatus.self, from: Data(json.utf8))
  }

  // The peers under keys of their own, as Tailscale's status keys them.
  private func keyed(_ peers: [String]) -> String {
    let entries = peers.enumerated()
      .map { "\"p\($0.offset)\": \($0.element)" }
    return entries.joined(separator: ",")
  }

  private func peer(
    _ name: String,
    os: String = "macOS",
    user: Int = 7,
    online: Bool = true,
    tags: String = "[]",
    ip: String
  ) -> String {
    """
    {"DNSName": "\(name).example.ts.net.", "OS": "\(os)", "UserID": \(user), "Online": \(online),
     "Tags": \(tags), "TailscaleIPs": ["\(ip)"]}
    """
  }

  @Test("only the same owner's Macs and Linux computers, never this Mac, Macs first, at most 24")
  func ownersMacs() throws {
    let peers = [
      peer("zed", online: false, ip: "100.64.0.9"),
      peer("work", ip: "100.64.0.2"),
      peer("colleague", user: 8, ip: "100.64.0.3"),
      peer("phone", os: "iOS", ip: "100.64.0.4"),
      peer("home", ip: "100.64.0.5"),
      peer("again", ip: "100.64.0.1"),
      peer("v6", ip: "fd7a:115c:a1e0::6"),
      peer("server", os: "linux", ip: "100.64.0.7"),
    ]
    let macs = TailnetMac.macs(in: try #require(status(peers)))
    #expect(macs.map(\.name) == ["v6", "work", "zed", "server"])
    #expect(macs.first?.route == TailnetRoute.address("fd7a:115c:a1e0::6"))
    let many = (0..<30)
      .map { peer("mac\($0)", ip: "100.64.1.\($0)") }
    #expect(TailnetMac.macs(in: try #require(status(many))).count == TailnetMacs.most)
  }

  @Test("a Mac whose address is outside Tailscale's ranges, or whose name isn't one label, is left out")
  func held() throws {
    let peers = [
      peer("lan", ip: "192.168.1.20"),
      """
      {"DNSName": "", "OS": "macOS", "UserID": 7, "Online": true, "TailscaleIPs": ["100.64.0.8"]}
      """,
    ]
    #expect(TailnetMac.macs(in: try #require(status(peers))).isEmpty)
  }

  @Test("a tagged Mac belongs to the tailnet, not its maker, so it is never listed; a tagged or user 0 Mac lists none")
  func taggedLeftOut() throws {
    let peers = [
      peer("server", tags: #"["tag:server"]"#, ip: "100.64.0.2"),
      peer("work", ip: "100.64.0.3"),
      peer("nobody", user: 0, ip: "100.64.0.4"),
    ]
    let listed = TailnetMac.macs(in: try #require(status(peers)))
    #expect(listed.map(\.name) == ["work"])
    #expect(TailnetMac.macs(in: try #require(status(peers, tags: #"["tag:ci"]"#))).isEmpty)
    #expect(TailnetMac.macs(in: try #require(status([peer("work", user: 0, ip: "100.64.0.3")], user: 0))).isEmpty)
  }

  @Test("a Mac whose only address is in the 4via6 range is left out, as that range reaches devices off the tailnet")
  func via6LeftOut() throws {
    let peers = [peer("behind", ip: "fd7a:115c:a1e0:b1a:0:1:c0a8:105"), peer("work", ip: "fd7a:115c:a1e0::3")]
    let listed = TailnetMac.macs(in: try #require(status(peers)))
    #expect(listed.map(\.name) == ["work"])
  }

  @Test("a status that doesn't say who this Mac is signed in as names no Mac")
  func noOwner() throws {
    let json = """
      {"Self": {"DNSName": "home.example.ts.net.", "OS": "macOS"},
       "Peer": {"a": {"DNSName": "work.example.ts.net.", "OS": "macOS", "TailscaleIPs": ["100.64.0.2"]}}}
      """
    let decoder = JSONDecoder()
    let status = try decoder.decode(TailscaleStatus.self, from: Data(json.utf8))
    #expect(TailnetMac.macs(in: status).isEmpty)
  }
}
