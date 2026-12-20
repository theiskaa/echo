import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct TailnetRouteTests {
  @Test("this Mac's own name and tailnet addresses are its routes; another device's never are, nor an address outside")
  func ownRoutes() throws {
    let status = Data(
      """
      {"Self": {"DNSName": "studio.example.ts.net.", "OS": "macOS",
                "TailscaleIPs": ["100.101.102.103", "fd7a:115c:a1e0::1234", "192.168.1.2"]},
       "Peer": {"a": {"DNSName": "work.example.ts.net.", "OS": "macOS", "TailscaleIPs": ["100.64.0.9"]}}}
      """.utf8
    )
    let expected = [
      try #require(TailnetRoute(.name, bytes: Array("studio.example.ts.net".utf8))),
      try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103])),
      try #require(
        TailnetRoute(
          .ipv6,
          bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34]
        )
      ),
    ]
    #expect(TailnetAnswer(tailscaleStatus: status)?.routes == expected)
    #expect(TailnetAnswer(tailscaleStatus: Data("{}".utf8)) == TailnetAnswer(routes: []))
    #expect(TailnetAnswer(tailscaleStatus: Data()) == nil)
  }

  @Test("an IPv4 address written as IPv6 is taken as the IPv4 one, in Tailscale's ranges or out of them")
  func mappedIsIPv4() throws {
    let route = try #require(TailnetRoute.address("::ffff:100.64.0.2"))
    #expect(route.kind == .ipv4)
    #expect(route.matches("::ffff:100.64.0.2"))
    #expect(TailnetRoute.address("::ffff:8.8.8.8") == nil)
  }

  @Test("one status gives both this Mac's routes and its own user's other Macs, and no one else's")
  func bothFromOne() throws {
    let status = Data(
      """
      {"Self": {"DNSName": "home.example.ts.net.", "OS": "macOS", "UserID": 7, "Online": true, "Tags": [],
                "TailscaleIPs": ["100.64.0.1"]},
       "Peer": {"a": {"DNSName": "work.example.ts.net.", "OS": "macOS", "UserID": 7, "Online": true, "Tags": [],
                      "TailscaleIPs": ["100.64.0.9"]},
                "b": {"DNSName": "theirs.example.ts.net.", "OS": "macOS", "UserID": 8, "Online": true, "Tags": [],
                      "TailscaleIPs": ["100.64.0.8"]}}}
      """.utf8
    )
    let answer = try #require(TailnetAnswer(tailscaleStatus: status))
    let route = try #require(TailnetRoute.address("100.64.0.9"))
    let work = try #require(TailnetMac(name: "work", route: route))
    #expect(answer.routes.map(\.address) == ["home.example.ts.net", "100.64.0.1"])
    #expect(answer.macs == [work])
  }
}
