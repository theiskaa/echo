import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct MacAvailabilityTests {
  private func mac(
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false,
    paired: Bool = true
  ) -> ListedMac {
    ListedMac(
      id: "work",
      name: "work",
      address: "work",
      online: online,
      sharing: sharing,
      otherKey: otherKey,
      pairedKey: paired ? KeyHash(bytes: Data("work".utf8)) : nil
    )
  }

  @Test("being opened comes before open here, and both before anything the Mac's facts say")
  func visitFirst() {
    let away = mac(online: false, sharing: false, otherKey: true)
    #expect(MacAvailability.of(away, opening: true, visiting: true) == .opening)
    #expect(MacAvailability.of(away, visiting: true) == .visiting)
    #expect(MacAvailability.of(away) == .otherKey)
  }

  @Test("another key comes before offline, offline before out of reach, and out of reach before sharing")
  func order() {
    let cases: [(ListedMac, MacAvailability)] = [
      (mac(online: false, sharing: nil, otherKey: true), .otherKey),
      (mac(online: false, sharing: false), .offline),
      (mac(online: nil, sharing: false), .outOfReach),
      (mac(online: nil, sharing: false, paired: false), .outOfReach),
      (mac(online: true, sharing: false), .notSharing),
      (mac(online: nil, sharing: true), .sharing),
      (mac(online: nil, sharing: nil), .unknown),
    ]
    #expect(cases.map { MacAvailability.of($0.0) } == cases.map(\.1))
  }
}
