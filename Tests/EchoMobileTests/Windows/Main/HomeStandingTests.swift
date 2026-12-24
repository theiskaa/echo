import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct HomeStandingTests {
  private let key = KeyHash(bytes: Data("Studio".utf8))

  // Studio as listed, paired unless `paired` says not.
  private func studio(
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false,
    paired: Bool = true
  ) -> ListedMac {
    ListedMac(
      id: "Studio.local",
      name: "Studio",
      address: "Studio.local",
      online: online,
      sharing: sharing,
      otherKey: otherKey,
      pairedKey: paired ? key : nil
    )
  }

  private func standing(_ mac: ListedMac, opening: Bool = false, visit: VisitShown? = nil) -> HomeStanding {
    let row = MacRowPresenter.row(
      mac,
      look: MacLook(),
      opening: opening ? mac.id : nil,
      visiting: nil
    )
    return HomeStanding.of(mac, row: row, visit: visit)
  }

  @Test("where facts conflict, a visit comes first, then never paired but there, then the order of every list of Macs")
  func conflicts() {
    let unanswered = VisitShown.studio(.ended(.cantReach(afterDrop: false)), choiceID: "Studio.local")
    let connecting = VisitShown.studio(.connecting, choiceID: "Studio.local")
    let shown = [
      standing(studio(online: false, otherKey: true, paired: false), visit: unanswered),
      standing(studio(online: false, otherKey: true), visit: connecting),
      standing(studio(online: false, otherKey: true), opening: true, visit: connecting),
      standing(studio(online: false, sharing: false, otherKey: true, paired: false)),
      standing(studio(online: false, sharing: nil, otherKey: true)),
      standing(studio(online: false, sharing: false)),
      standing(studio(online: nil, sharing: false)),
      standing(studio(online: true, sharing: false)),
      standing(studio(online: nil, sharing: nil)),
      standing(studio()),
      standing(studio(online: false), opening: true),
      standing(studio(online: nil, sharing: false, paired: false)),
    ]
    #expect(
      shown.map(\.kind) == [
        .unanswered, .visit, .opening, .found, .otherKey, .offline, .cantReach, .notSharing, .unknown, .ready,
        .offline, .cantReach,
      ]
    )
    #expect(
      shown.map(\.state) == [
        HomeWords.didntAnswer, connecting.chrome.status, connecting.chrome.status, HomeWords.notPaired,
        MacWords.otherKey, MacWords.offline, MacWords.cantReach, HomeWords.sharingOff, MacWords.looking,
        HomeWords.ready, MacWords.offline, MacWords.cantReach,
      ]
    )
    #expect(shown.map(\.dot) == [nil, nil, nil, nil, .caution, nil, nil, nil, nil, .live, nil, nil])
    #expect(shown.map(\.away) == [true, false, false, false, false, true, true, false, false, false, true, true])
  }
}
