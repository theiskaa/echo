import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront

/// What forgetting a paired Mac clears of what was chosen for it.
struct ForgetRuleTests {
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: true)

  @Test("a Mac's choices are kept by its key, then by the address it was opened at, if it was")
  func keys() {
    var connected = work
    connected.address = nil
    #expect(ForgetRule.keys(of: work) == [work.choiceID, "work.local"])
    #expect(ForgetRule.keys(of: connected) == [work.choiceID])
  }

  @Test("what was chosen goes only once the Mac is paired neither way")
  func gone() {
    var opened = work
    opened.mayConnectHere = false
    #expect(!ForgetRule.isGone(work, from: [opened]))
    #expect(ForgetRule.isGone(work, from: []))
  }

  @Test("forgetting drops the look chosen by the Mac's key and at its address, and no other Mac's")
  func looks() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: work.choiceID)
    looks.keep(MacLook(name: "Old"), for: "work.local")
    looks.keep(MacLook(name: "Mini"), for: "mini.local")
    ForgetRule(extras: [])
      .forget(work, in: &looks)
    var left = MacLooks()
    left.keep(MacLook(name: "Mini"), for: "mini.local")
    #expect(looks == left)
  }

  @Test("each extra a front end keeps is cleared under each key, key by key, and one keeping none clears none")
  func extras() {
    let rule = ForgetRule(extras: [.pointing, .zooms, .lines])
    let id = work.choiceID
    #expect(
      rule.cleared(work) == [
        .init(extra: .pointing, key: id), .init(extra: .zooms, key: id), .init(extra: .lines, key: id),
        .init(extra: .pointing, key: "work.local"), .init(extra: .zooms, key: "work.local"),
        .init(extra: .lines, key: "work.local"),
      ]
    )
    let none = ForgetRule(extras: [])
    #expect(none.cleared(work).isEmpty)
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
