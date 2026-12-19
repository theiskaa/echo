import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct LookReportTests {
  private let key = KeyHash(bytes: Data(repeating: 7, count: 32))

  @Test("a look's report counts each Mac found once for each list, this network first, and what else was asked")
  func eachOnce() {
    let studio = FoundMac(name: "Studio", address: "studio.local", online: true)
    let directory = MacDirectory(
      paired: [PairedMac(name: "Studio", address: "studio.local", key: key, mayConnectHere: false)],
      onTailnet: [
        FoundMac(name: "work", address: "work.tail1.ts.net", online: true),
        FoundMac(name: "Studio", address: "studio.local", online: true),
      ],
      onNetwork: [studio]
    )
    let report = LookReport(
      directory: directory,
      network: NearbyLook(macs: [studio], browse: .underWay(after: .milliseconds(400))),
      answers: ["studio.local": .sharing(key), "work.tail1.ts.net": .noAnswer, "100.101.102.103": .refused]
    )
    #expect(
      report.line
        == "Look: this network under way after 400 ms, adverts 1: 1 sharing; tailnet 1: 1 no answer in time; "
        + "elsewhere asked 1: 1 refused"
    )
  }

  @Test("a look says of each advert what it led to, on the same advert as it was heard, with no name or address")
  func eachAdvert() {
    let heard = [
      FoundMac(name: "Workshop", address: "workshop.local", online: true),
      FoundMac(name: "Friend's Mac", address: "friends-mac.local", online: true),
      FoundMac(name: "Printer Mac", address: "printer.local", online: true),
    ]
    let listed = [FoundMac(name: "desk", address: "100.64.0.2", online: nil)]
    // Two adverts of one host, one with none, and one past the Macs listed.
    let adverts = ["workshop.local", "workshop.local", "friends-mac.local", "printer.local", nil, "past.local"]
    let report = LookReport(
      directory: MacDirectory(onTailnet: listed, onNetwork: heard),
      network: NearbyLook(macs: heard, browse: .underWay(after: .milliseconds(412)), adverts: adverts, tooMany: true),
      answers: ["workshop.local": .sharing(key), "friends-mac.local": .cantTell]
    )
    #expect(
      report.line
        == "Look: this network under way after 412 ms, adverts 6: 1 can't tell, 1 no host, 2 not asked, 2 sharing, "
        + "more not kept; tailnet 1: 1 not asked; elsewhere asked 0"
    )
    #expect(!report.line.contains("Friend"))
    #expect(!report.line.contains(".local"))
  }
}
