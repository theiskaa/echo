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

  @Test("an IPv6 address can be typed in brackets")
  func bracketedIPv6Address() {
    #expect(TypedAddress.address("[fd7a::1]") == "fd7a::1")
  }

  @Test("an IPv6 address with a lone bracket is refused")
  func loneBracket() {
    #expect(TypedAddress.address("[fd7a::1") == nil)
    #expect(TypedAddress.address("fd7a::1]") == nil)
    #expect(TypedAddress.address("[[fd7a::1]]") == nil)
  }

  @Test("a name's last dot is dropped")
  func lastDotDropped() {
    #expect(TypedAddress.address("studio.example.ts.net.") == "studio.example.ts.net")
  }

  @Test("a name with an empty label or a label that starts or ends with a dash is refused")
  func badLabels() {
    #expect(TypedAddress.address(".") == nil)
    #expect(TypedAddress.address("-") == nil)
    #expect(TypedAddress.address("a..b") == nil)
    #expect(TypedAddress.address("studio-.local") == nil)
  }

  @Test("numbers no IPv4 address reads are refused")
  func badIPv4Address() {
    #expect(TypedAddress.address("300.1.1.1") == nil)
    #expect(TypedAddress.address("100.64.187.73") == "100.64.187.73")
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
