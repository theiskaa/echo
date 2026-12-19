import Network
import Testing

@testable import EchoLink

struct DataCountQUICTests {
  @Test("a link's route is told by the other Mac's address: IPv6 or not, and inside Tailscale's ranges or not")
  func route() {
    let port = NWEndpoint.Port(integerLiteral: 7678)
    let routes = ["192.168.1.20", "fe80::1", "100.101.102.103", "fd7a:115c:a1e0::1", "::ffff:100.101.102.103"]
      .map { DataCount.Route(.hostPort(host: NWEndpoint.Host($0), port: port)) }
    #expect(
      routes == [
        DataCount.Route(ipv6: false, tailnet: false),
        DataCount.Route(ipv6: true, tailnet: false),
        DataCount.Route(ipv6: false, tailnet: true),
        DataCount.Route(ipv6: true, tailnet: true),
        DataCount.Route(ipv6: false, tailnet: true),
      ]
    )
    let mapped = ["::ffff:192.168.1.20", "::ffff:100.64.0.1", "fd7a:115c:a1e0:b1a::1"]
      .map { DataCount.Route(.hostPort(host: NWEndpoint.Host($0), port: port)) }
    #expect(
      mapped == [
        DataCount.Route(ipv6: false, tailnet: false),
        DataCount.Route(ipv6: false, tailnet: true),
        DataCount.Route(ipv6: true, tailnet: true),
      ]
    )
    #expect(DataCount.Route(nil) == .unknown)
    #expect(DataCount.Route(nil).logLine == "a way it can't tell, counted as IPv4 on the LAN")
  }
}
