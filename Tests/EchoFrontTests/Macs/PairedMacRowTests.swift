import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct PairedMacRowTests {
  private let key = KeyHash(bytes: Data(repeating: 4, count: 32))

  @Test("a paired Mac is written by its key alone, apart in each Settings list, and with the key word where it is kept")
  func formats() {
    let mac = PairedMac(name: "Studio", address: "studio.local", key: key, mayConnectHere: true)
    let bare = key.bytes.base64EncodedString()
    #expect(mac.rowID == bare)
    #expect(mac.allowedRowID == "allowed " + bare)
    #expect(mac.openedRowID == "opened " + bare)
    #expect(mac.choiceID == "key " + bare)
    #expect(mac.choiceID == ListedMac.choiceID(key: key))
  }

  @Test("a paired Mac is found by its key alone or by what it is kept by, and by nothing else")
  func lookups() {
    let other = KeyHash(bytes: Data(repeating: 5, count: 32))
    let macs = [
      PairedMac(name: "Studio", address: "studio.local", key: key, mayConnectHere: true),
      PairedMac(name: "Desk", address: nil, key: other, mayConnectHere: false),
    ]
    #expect(macs.mac(row: macs[1].rowID) == macs[1])
    #expect(macs.mac(choiceID: macs[0].choiceID) == macs[0])
    #expect(macs.mac(row: macs[0].choiceID) == nil)
    #expect(macs.mac(choiceID: macs[0].rowID) == nil)
    #expect(macs.mac(row: macs[0].openedRowID) == nil)
  }
}
