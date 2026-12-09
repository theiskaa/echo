import Testing

@testable import EchoLink

struct TypedAddressTests {
  @Test("a MagicDNS name can be typed")
  func magicDNSName() {
    #expect(TypedAddress.address("Studio.example.ts.net") == "studio.example.ts.net")
  }

  @Test("an IPv6 address can be typed")
  func ipv6Address() {
    #expect(TypedAddress.address("FD7A:115C:A1E0::1") == "fd7a:115c:a1e0::1")
  }

  @Test("a name with a colon that isn't an address is refused")
  func colonInName() {
    #expect(TypedAddress.address("studio:7678") == nil)
  }

  @Test("spaces around a name are dropped")
  func spacesDropped() {
    #expect(TypedAddress.address("  studio \n") == "studio")
  }

  @Test("nothing typed can't be paired")
  func nothingTyped() {
    #expect(TypedAddress.address("") == nil)
    #expect(TypedAddress.address("   ") == nil)
  }
}
