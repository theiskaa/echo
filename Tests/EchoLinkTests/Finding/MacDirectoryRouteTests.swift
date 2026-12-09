import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct MacDirectoryRouteTests {
  @Test(
    "a Mac found on the tailnet is reached over it, one found on this network over that, and one not found has none"
  )
  func routes() {
    let directory = MacDirectory(
      paired: [],
      onTailnet: [FoundMac(name: "work", address: "work.ts.net", online: true)],
      onNetwork: [FoundMac(name: "studio", address: "Studio.local", online: true)]
    )
    #expect(directory.route(to: "work.ts.net") == .tailnet)
    #expect(directory.route(to: "Studio.local") == .network)
    #expect(directory.route(to: "away.local") == nil)
  }

  @Test("a route is reached over Tailscale")
  func pairedRoute() throws {
    var mac = PairedMac(
      name: "air",
      address: "air.local",
      key: KeyHash(bytes: Data(repeating: 3, count: 32)),
      mayConnectHere: false
    )
    mac.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    let directory = MacDirectory(paired: [mac])
    #expect(directory.route(to: "100.101.102.103") == .tailnet)
    #expect(directory.route(to: "air.local") == nil)
  }

  @Test("every route of a paired Mac is reached over Tailscale, an address however it is written")
  func everyRoute() throws {
    var mac = PairedMac(
      name: "air",
      address: "air.local",
      key: KeyHash(bytes: Data(repeating: 3, count: 32)),
      mayConnectHere: false
    )
    mac.routes = [
      try #require(TailnetRoute(.name, bytes: Array("air.tail1.example".utf8))),
      try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103])),
      try #require(TailnetRoute(.ipv6, bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 10))),
    ]
    let directory = MacDirectory(paired: [mac])
    #expect(directory.route(to: "Air.tail1.example") == .tailnet)
    #expect(directory.route(to: "fd7a:115c:a1e0::") == .tailnet)
  }

  @Test("a MagicDNS name is reached over Tailscale")
  func magicDNSName() {
    let directory = MacDirectory()
    #expect(directory.route(to: "studio.tail1.ts.net") == .tailnet)
  }
}
