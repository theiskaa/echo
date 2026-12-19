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
    #expect(heard.adverts.count == 2)
  }

  @Test("an advert with no host to dial counts as heard but lists no Mac, and this Mac's own is left out")
  func countsWhatCantBeAsked() {
    var heard = NearbyHeard(skipping: "Home.local")
    heard.advert("Studio", host: nil)
    heard.advert("Home", host: "home.local")
    heard.advert("Work", host: "work.local")
    heard.advert("Work again", host: "work.local")
    #expect(heard.macs.map(\.address) == ["work.local"])
    let expected: [String: String?] = ["Studio": nil, "Work": "work.local", "Work again": "work.local"]
    #expect(heard.adverts == expected)
  }

  @Test("a network sending many adverts costs a look no more than it keeps, and the look says more came")
  func bounded() {
    var heard = NearbyHeard(skipping: nil)
    let numbers = 0..<1000
    for number in numbers {
      heard.advert("Mac \(number)", host: "mac-\(number).local")
    }
    #expect(heard.adverts.count == NearbyHeard.most)
    #expect(heard.macs.count == NearbyHeard.most)
    #expect(heard.tooMany)
    heard.advert("Mac 0", host: "mac-0.local")
    #expect(heard.adverts.count == NearbyHeard.most)
  }

  @Test("a later advert under the same name takes the earlier one's place, with its host or without one")
  func laterReplaces() {
    var heard = NearbyHeard(skipping: nil)
    heard.advert("Studio", host: nil)
    heard.advert("Work", host: "work.local")
    heard.advert("Studio", host: "studio.local")
    heard.advert("Work", host: "work-2.local")
    #expect(heard.macs.map(\.address) == ["studio.local", "work-2.local"])
    let expected: [String: String?] = ["Studio": "studio.local", "Work": "work-2.local"]
    #expect(heard.adverts == expected)
  }
}
