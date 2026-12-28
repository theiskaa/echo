import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront

/// What forgetting a paired Mac clears of what was chosen for it.
struct ForgetRuleTests {
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)

  @Test("what is kept for a Mac is kept by its key, then by the address it was opened at, if it was")
  func keys() {
    var connected = work
    connected.address = nil
    #expect(ForgetRule.keys(of: work) == [work.choiceID, "work.local"])
    #expect(ForgetRule.keys(of: connected) == [work.choiceID])
  }

  @Test("what is kept goes only once the Mac is paired neither way")
  func gone() {
    var opened = work
    opened.mayConnectHere = false
    #expect(!ForgetRule.isGone(work, from: [opened]))
    #expect(ForgetRule.isGone(work, from: []))
  }

  @Test("forgetting the Mac a visit is open to ends the visit first, but not another Mac, nor once it ended")
  func endsVisit() {
    let mac = ListedMac.sharing("work", at: "work.local", key: work.key)
    let mini = ListedMac.sharing("mini", at: "mini.local")
    let visit = { (ended: Bool) in
      VisitShown.connected(at: "work.local", choiceID: mac.choiceID, ended: ended)
    }
    #expect(ForgetRule.endsVisit(mac, visit: visit(false)))
    #expect(!ForgetRule.endsVisit(mac, visit: visit(true)))
    #expect(!ForgetRule.endsVisit(mini, visit: visit(false)))
    #expect(!ForgetRule.endsVisit(mac, visit: nil))
  }

  @Test("forgetting a Mac of the same name with another key, at the open Mac's address, leaves the visit")
  func reusedAddress() {
    let other = PairedMac(name: "work", address: "work.local", key: .sample("other"), mayConnectHere: false)
    let listed = { (key: KeyHash?, address: String) in
      ListedMac.sharing("work", at: address, key: key)
    }
    let visit = VisitShown.connected(at: "work.local", choiceID: work.choiceID)
    #expect(!ForgetRule.endsVisit(listed(other.key, "work.local"), visit: visit))
    #expect(ForgetRule.endsVisit(listed(work.key, "work.ts.net"), visit: visit))
    #expect(ForgetRule.endsVisit(listed(nil, "work.local"), visit: visit))
    let keyless = VisitShown.connected(at: "work.local")
    #expect(ForgetRule.endsVisit(listed(other.key, "work.local"), visit: keyless))
  }
}
