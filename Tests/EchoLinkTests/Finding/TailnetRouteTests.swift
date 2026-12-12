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
}
