import EchoLink
import EchoUI
import Testing

@testable import EchoFront

struct MacPagePresenterTests {
  private func listed(
    _ name: String,
    at address: String? = nil,
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false
  ) -> ListedMac {
    let address = address ?? name
    return ListedMac(id: address, name: name, address: address, online: online, sharing: sharing, otherKey: otherKey)
  }

  private func page(_ mac: ListedMac, facts: PageFacts = PageFacts(here: .mac)) -> MacPageState {
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: nil, visiting: nil)
    return MacPagePresenter.page(mac, row: row, facts: facts, opening: nil, visiting: nil, edit: nil)
  }

  @Test("a Mac's page carries the editor only while that Mac is changed from its page")
  func editorOnPage() {
    let mac = listed("work")
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: nil, visiting: nil)
    let edit = MacEdit(.other(id: mac.choiceID), place: .onPage, own: "work", look: MacLook())
    let onPage = MacEditorPresenter.state(edit, target: .mac(mac.id), here: .mac)
    let onRow = MacEditorPresenter.state(
      MacEdit(.other(id: mac.choiceID), place: .onRow, own: "work", look: MacLook()),
      target: .mac(mac.id),
      here: .mac
    )
    let another = MacEditorPresenter.state(edit, target: .mac("studio"), here: .mac)
    let pages = [onPage, onRow, another].map { editor in
      MacPagePresenter.page(
        mac,
        row: row,
        facts: PageFacts(here: .mac),
        opening: nil,
        visiting: nil,
        edit: nil,
        editor: editor
      )
    }
    #expect(pages.map(\.editor) == [onPage, nil, nil])
  }

  @Test("a Mac never paired found on Tailscale also says Allow is clicked there, and one on this network doesn't")
  func allowThere() {
    let mac = listed("isswork", at: "100.64.0.2")
    let tailnet = PageFacts(here: .iPhone, unpaired: [mac.id], routes: [mac.id: .tailnet])
    let network = PageFacts(here: .iPhone, unpaired: [mac.id], routes: [mac.id: .network])
    let there = "Opening it asks isswork to allow this iPhone. Click Allow on isswork when you're there."
    #expect(page(mac, facts: tailnet).note == there)
    #expect(page(mac, facts: network).note == "Opening it asks isswork to allow this iPhone.")
  }

  @Test("a Mac not sharing can't be opened and says how to open it")
  func notSharing() {
    let shown = page(listed("work", sharing: false))
    #expect(shown.canOpen == false)
    #expect(shown.open == MacWords.notSharingButton)
    #expect(shown.note == MacWords.turnOnSharing("work"))
  }

  @Test("a Mac answering with another key takes care, and Check… explains")
  func otherKey() {
    let shown = page(listed("work", otherKey: true))
    #expect(shown.badge?.tone == .waiting)
    #expect(shown.open == MacWords.check)
    #expect(shown.canOpen == true)
  }

  @Test("an offline Mac's page can't be opened and says how to reach it")
  func offline() {
    let shown = page(listed("Air", online: false, sharing: nil))
    #expect(!shown.canOpen)
    #expect(shown.isDimmed)
    #expect(shown.open == MacWords.offlineButton)
    #expect(shown.note == MacWords.wakeIt)
  }

  @Test("a Mac found on the tailnet says so, and one on this network says that")
  func routes() {
    let routes: [String: MacRoute] = ["work.ts.net": .tailnet, "Studio.local": .network]
    let facts = PageFacts(here: .mac, routes: routes)
    #expect(page(listed("work", at: "work.ts.net"), facts: facts).line == MacWords.reachedOverTailscale)
    #expect(page(listed("studio", at: "Studio.local"), facts: facts).line == MacWords.onThisNetwork)
  }

  @Test("a page read on an iPad names this iPad, where a Mac's names this Mac")
  func here() {
    let unpaired = page(listed("isswork"), facts: PageFacts(here: .iPad, unpaired: ["isswork"]))
    #expect(unpaired.note == MacWords.asksToAllow("isswork", here: .iPad))
    #expect(page(listed("isswork"), facts: PageFacts(here: .iPad)).note == MacWords.notOpened(.iPad))
    #expect(MacWords.notOpened(.iPad) != MacWords.notOpened(.mac))
  }
}
