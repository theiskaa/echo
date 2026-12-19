import Network
import Testing

@testable import EchoLink

struct DoorAddressTests {
  @Test("IPv6 addresses in one /64 are one address at the door, as one device can take any of them")
  func ipv6ByNetwork() {
    #expect(DoorAddress("2001:db8:1:2::1") == DoorAddress("2001:db8:1:2:ffff:ffff:ffff:ffff"))
    #expect(DoorAddress("2001:db8:1:2::1") != DoorAddress("2001:db8:1:3::1"))
  }

  @Test("an IPv4 address counts whole, and the same address written as IPv6 is the same one")
  func ipv4Whole() {
    #expect(DoorAddress("10.0.0.1") != DoorAddress("10.0.0.2"))
    let mapped = IPv6Address("::ffff:10.0.0.1")
    #expect(mapped.map { DoorAddress(.ipv6($0)) } == DoorAddress("10.0.0.1"))
    #expect(mapped.map { DoorAddress(.ipv6($0)) } != DoorAddress("10.0.0.2"))
  }

  @Test("a path that names no address and port gives none")
  func noAddress() {
    #expect(DoorAddress(nil as NWEndpoint?) == nil)
    #expect(DoorAddress(NWEndpoint.service(name: "host", type: "_echo._udp", domain: "local", interface: nil)) == nil)
    #expect(DoorAddress(NWEndpoint.hostPort(host: "::1", port: 1)) == DoorAddress("::1"))
  }
}
