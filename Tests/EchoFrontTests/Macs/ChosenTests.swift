import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct ChosenTests {
  private func listed(_ name: String, at address: String? = nil, key: KeyHash? = nil) -> ListedMac {
    let address = address ?? name
    return ListedMac.sharing(name, at: address, key: key)
  }

  @Test("the first Mac is chosen until the person chooses another, and again once theirs is gone")
  func selection() {
    let macs = [listed("Office"), listed("Studio")]
    #expect(Chosen.row(nil, in: macs) == .mac("Office"))
    #expect(Chosen.row(.mac(choiceID: "Studio"), in: macs) == .mac("Studio"))
    #expect(Chosen.row(.mac(choiceID: "gone"), in: macs) == .mac("Office"))
    #expect(Chosen.row(.add, in: macs) == .add)
    #expect(Chosen.row(nil, in: []) == nil)
  }

  @Test("a paired Mac chosen stays chosen when a look finds it at another address")
  func stableChoice() {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    let before = listed("Studio", at: "studio.ts.net", key: key)
    let after = listed("Studio", at: "Studio.local", key: key)
    let choice = Chosen.mac(choiceID: before.choiceID)
    #expect(Chosen.row(choice, in: [listed("Office"), after]) == .mac("Studio.local"))
  }

  @Test("the choice goes on with a visit to its Mac, under its key once paired or its address again, and no other does")
  func followsVisit() {
    let (address, key) = ("Studio.local", ListedMac.choiceID(key: .sample("Studio")))
    let (byAddress, byKey) = (Chosen.mac(choiceID: address), Chosen.mac(choiceID: key))
    let office = Chosen.mac(choiceID: "Office")
    #expect(byAddress.following(address, to: key) == byKey)
    #expect(byKey.following(key, to: address) == byAddress)
    #expect(office.following(address, to: key) == office)
    #expect(Chosen.add.following(address, to: key) == .add)
    #expect(office.following(nil, to: key) == office)
  }
}
