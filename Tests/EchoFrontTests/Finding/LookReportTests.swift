import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct LookReportTests {
  private let key = KeyHash(bytes: Data(repeating: 7, count: 32))

  @Test("a look's report counts each answer once, under where it was found")
  func eachOnce() {
    let directory = MacDirectory(
      paired: [PairedMac(name: "Studio", address: "studio.local", key: key, mayConnectHere: false)],
      onTailnet: [FoundMac(name: "work", address: "work.tail1.ts.net", online: true)],
      onNetwork: [FoundMac(name: "Studio", address: "studio.local", online: true)]
    )
    let report = LookReport(
      directory: directory,
      browse: .underWay(after: .milliseconds(400)),
      answers: ["studio.local": .sharing(key), "work.tail1.ts.net": .noAnswer, "100.101.102.103": .refused]
    )
    #expect(report.fromNetwork == [.sharing(key)])
    #expect(report.fromTailnet == [.noAnswer])
    #expect(report.elsewhere == [.refused])
  }

  @Test("a look that heard an advert whose Mac didn't answer says so, with no name or address")
  func heardNotAnswered() {
    let directory = MacDirectory(
      onNetwork: [
        FoundMac(name: "issBook", address: "issbook.local", online: true),
        FoundMac(name: "Friend's Mac", address: "friends-mac.local", online: true),
      ]
    )
    let report = LookReport(
      directory: directory,
      browse: .underWay(after: .milliseconds(412)),
      answers: ["issbook.local": .sharing(key), "friends-mac.local": .noAnswer]
    )
    #expect(
      report.line
        == "Look: this network under way after 412 ms, 2 adverts, asked 2: 1 no answer in time, 1 sharing; tailnet 0, "
        + "asked none; elsewhere asked none"
    )
    #expect(!report.line.contains("Friend"))
    #expect(!report.line.contains(".local"))
  }
}
