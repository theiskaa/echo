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
    #expect(directory.route(to: "away.ts.net") == nil)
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
}
