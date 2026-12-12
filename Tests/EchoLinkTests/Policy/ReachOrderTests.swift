import EchoWire
import Testing

@testable import EchoLink

struct ReachOrderTests {
  private let name = TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8))
  private let ipv4 = TailnetRoute(.ipv4, bytes: [100, 101, 102, 103])
  private let ipv6 = TailnetRoute(
    .ipv6,
    bytes: [0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0] + Array(repeating: 0, count: 8) + [0x12, 0x34]
  )

  @Test("the asked address is tried first")
  func askedFirst() throws {
    let routes = [try #require(name), try #require(ipv4)]
    #expect(ReachOrder.addresses(asked: "work.local", routes: routes).first == "work.local")
    #expect(ReachOrder.addresses(asked: "work.local", routes: []) == ["work.local"])
  }

  @Test("where the Mac is kept is tried after the address asked and before its route, each address once")
  func keptBetween() throws {
    let routes = [try #require(ipv4)]
    let tried = ReachOrder.addresses(asked: "100.64.0.2", kept: "work.local", routes: routes)
    #expect(tried == ["100.64.0.2", "work.local", "100.101.102.103"])
    #expect(ReachOrder.addresses(asked: "work.local", kept: "work.local", routes: []) == ["work.local"])
  }

  @Test("one route is tried, its address before its name")
  func oneRoute() throws {
    let routes = [try #require(name), try #require(ipv6), try #require(ipv4)]
    #expect(ReachOrder.addresses(asked: "work.local", routes: routes) == ["work.local", "100.101.102.103"])
    let noIPv4 = [try #require(name), try #require(ipv6)]
    #expect(ReachOrder.addresses(asked: "work.local", routes: noIPv4) == ["work.local", "fd7a:115c:a1e0:0:0:0:0:1234"])
  }

  @Test("the route a code carries is the IPv4 address, else the IPv6 one, and never the name")
  func codesAddress() throws {
    let (name, ipv4, ipv6) = (try #require(name), try #require(ipv4), try #require(ipv6))
    #expect(ReachOrder.address([name, ipv6, ipv4]) == ipv4)
    #expect(ReachOrder.address([name, ipv6]) == ipv6)
    #expect(ReachOrder.address([name]) == nil)
    #expect(ReachOrder.address([]) == nil)
  }

  @Test("the name is tried when the routes hold no address")
  func nameLast() throws {
    let routes = [try #require(name)]
    #expect(ReachOrder.addresses(asked: "work.local", routes: routes) == ["work.local", "work.example.ts.net"])
  }

  @Test("no address is tried twice")
  func once() throws {
    let routes = [try #require(ipv4)]
    #expect(ReachOrder.addresses(asked: "100.101.102.103", routes: routes) == ["100.101.102.103"])
  }
}
