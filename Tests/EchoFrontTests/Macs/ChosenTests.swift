import EchoLink
import Foundation
import Testing

@testable import EchoFront

struct ChosenTests {
  private func listed(_ name: String, at address: String? = nil, key: KeyHash? = nil) -> ListedMac {
    let address = address ?? name
    return ListedMac(
      id: address,
      name: name,
      address: address,
      online: true,
      sharing: true,
      otherKey: false,
      pairedKey: key
    )
  }

  @Test("the first Mac is chosen until the person chooses another, and again once theirs is gone")
  func selection() {
    let macs = [listed("isswork"), listed("Studio")]
    #expect(Chosen.row(nil, in: macs) == .mac("isswork"))
    #expect(Chosen.row(.mac(choiceID: "Studio"), in: macs) == .mac("Studio"))
    #expect(Chosen.row(.mac(choiceID: "gone"), in: macs) == .mac("isswork"))
    #expect(Chosen.row(.add, in: macs) == .add)
    #expect(Chosen.row(nil, in: []) == nil)
  }

  @Test("a paired Mac chosen stays chosen when a look finds it at another address")
  func stableChoice() {
    let key = KeyHash(bytes: Data(repeating: 7, count: 32))
    let before = listed("Studio", at: "studio.ts.net", key: key)
    let after = listed("Studio", at: "Studio.local", key: key)
    let choice = Chosen.mac(choiceID: before.choiceID)
    #expect(Chosen.row(choice, in: [listed("isswork"), after]) == .mac("Studio.local"))
  }
}
