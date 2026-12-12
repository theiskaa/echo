import Testing

@testable import EchoLink

struct NearbyHeardTests {
  @Test("an advert that went before the look ended still counts, as the Mac was there")
  func goneStillCounts() {
    var heard = NearbyHeard(skipping: nil)
    heard.advert("Studio", host: "studio.local")
    heard.advert("Work", host: "work.local")
    // A later update of the browse no longer has Studio.
    heard.advert("Work", host: "work.local")
    #expect(heard.macs.map(\.address) == ["studio.local", "work.local"])
    #expect(heard.adverts == 2)
  }

  @Test("an advert with no host to dial counts as heard but lists no Mac, and this Mac's own is left out")
  func countsWhatCantBeAsked() {
    var heard = NearbyHeard(skipping: "Home.local")
    heard.advert("Studio", host: nil)
    heard.advert("Home", host: "home.local")
    heard.advert("Work", host: "work.local")
    heard.advert("Work again", host: "work.local")
    #expect(heard.macs.map(\.address) == ["work.local"])
    #expect(heard.adverts == 3)
  }
}
