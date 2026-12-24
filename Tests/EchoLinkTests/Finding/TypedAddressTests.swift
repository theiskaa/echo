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

  @Test("the name a Mac shows can be typed, for the label its networks make of it")
  func shownName() {
    #expect(TypedAddress.address("Ada's MacBook Pro") == "adas-macbook-pro")
    #expect(TypedAddress.address(" Ada\u{2019}s MacBook Pro (2) ") == "adas-macbook-pro-2")
    #expect(TypedAddress.address("Office  M4") == "office-m4")
  }

  @Test("a name typed is known again for the Mac dialled by it, on this network or not, and for no other")
  func namesDialled() {
    #expect(TypedAddress.names("Studio", dialled: "studio"))
    #expect(TypedAddress.names("Studio", dialled: "Studio.local"))
    #expect(!TypedAddress.names("Studio", dialled: "studio-2.local"))
    #expect(!TypedAddress.names("", dialled: ".local"))
  }

  @Test("a name with a space the Mac may write another way, or that is an address mistyped, is refused")
  func shownNameUnsure() {
    for name in ["Zo\u{EB}'s Mac", "Ada - Work", "studio .example.ts.net", "100 64 0 7", "'"] {
      #expect(TypedAddress.address(name) == nil, "\(name)")
    }
  }

  @Test("text halfway to a name or an address is begun, and text that can't go on to be one is not")
  func begun() {
    for text in ["", " ", "studio-", "studio.", "Ada's ", "100.64.", "fd7a:", "1:2:3:4:5:6:7:", "[", "[fd7a:115c"] {
      #expect(TypedAddress.isBegun(by: text), "\(text)")
    }
    for text in ["studio_1", "a..", "-", "studio:7", "100.64.0.700", "Zo\u{EB}", "studio/"] {
      #expect(!TypedAddress.isBegun(by: text), "\(text)")
    }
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
