import EchoLink
import EchoModel
import EchoTestSupport
import EchoWire
import Foundation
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
    return MacPagePresenter.page(mac, row: row, facts: facts, opening: nil, edit: nil)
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
        edit: nil,
        editor: editor
      )
    }
    #expect(pages.map(\.editor) == [onPage, nil, nil])
  }

  @Test("a paired Mac's page goes by its key, so it is the same page as a look finds the Mac at another address")
  func samePage() {
    let addresses = ["studio.local", "studio.example.ts.net"]
    let pages = addresses.map { address in
      var mac = listed("Studio", at: address)
      mac.pairedKey = .sample("Studio")
      return page(mac)
    }
    #expect(pages.map(\.id) == addresses)
    #expect(pages.first?.choiceID == pages.last?.choiceID)
  }

  @Test("a Mac not sharing can't be opened and says first how to open it")
  func notSharing() {
    let shown = page(listed("work", sharing: false))
    #expect(shown.canOpen == false)
    #expect(shown.line == MacWords.notSharingTurnOn)
    #expect(shown.note == nil)
  }

  @Test("a Mac answering with another key takes care, and Check… explains")
  func otherKey() {
    let shown = page(listed("work", otherKey: true))
    #expect(shown.badge?.tone == .waiting)
    #expect(shown.open == MacWords.check)
    #expect(shown.canOpen == true)
  }

  @Test("an offline Mac's page can't be opened and says first how to reach it, the Mac faded with no badge")
  func offline() {
    let shown = page(listed("Air", online: false, sharing: nil))
    #expect(!shown.canOpen)
    #expect(shown.isDimmed)
    #expect(shown.badge == nil)
    #expect(shown.line == MacWords.offlineWakeIt)
    #expect(shown.note == nil)
  }

  @Test("a device out of reach says what to check, and Tailscale too where it was reached over it before")
  func outOfReach() throws {
    let mac = listed("work", online: nil, sharing: false)
    #expect(page(mac).note == ViewerWords.cantReachBody("work"))
    var known = PairedMac(name: "work", address: "work", key: .sample("work"), mayConnectHere: false)
    known.routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    let routed = PageFacts(here: .mac, openedHere: [mac.id: known])
    #expect(page(mac, facts: routed).note == ViewerWords.cantReachRoutedBody("work"))
  }

  @Test("a Mac found on the tailnet says so, one on this network says that, and one found by neither yet is sharing")
  func routes() {
    let routes: [String: MacRoute] = ["work.ts.net": .tailnet, "Studio.local": .network]
    let facts = PageFacts(here: .mac, routes: routes)
    #expect(page(listed("work", at: "work.ts.net"), facts: facts).line == MacWords.reachedOverTailscale)
    #expect(page(listed("studio", at: "Studio.local"), facts: facts).line == MacWords.onThisNetwork)
    #expect(page(listed("mini", at: "mini.local"), facts: facts).line == MacWords.ready)
  }

  @Test("a Mac being opened keeps its page as it stood, the button pressed greyed out", arguments: [false, true])
  func opening(otherKey: Bool) {
    let mac = listed("work", otherKey: otherKey)
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: "work", visiting: "work")
    let facts = PageFacts(here: .mac, routes: ["work": .network])
    var stood = page(mac, facts: facts)
    stood.canOpen = false
    #expect(MacPagePresenter.page(mac, row: row, facts: facts, opening: "work", edit: nil) == stood)
  }

  @Test("a page read on an iPad names this iPad, where a Mac's names this Mac")
  func here() {
    let unpaired = page(listed("Office"), facts: PageFacts(here: .iPad, unpaired: ["Office"]))
    #expect(unpaired.note == MacWords.asksToAllow(here: .iPad))
    #expect(page(listed("Office"), facts: PageFacts(here: .iPad)).note == MacWords.notOpened(.iPad))
    #expect(MacWords.notOpened(.iPad) != MacWords.notOpened(.mac))
  }

  @Test("where facts conflict, the page takes its badge, line, button and note in the order its row does")
  func conflicts() {
    let key = KeyHash(bytes: Data("work".utf8))
    var otherKeyOffline = listed("work", online: false, sharing: nil, otherKey: true)
    otherKeyOffline.pairedKey = key
    var outOfReach = listed("work", online: nil, sharing: false)
    outOfReach.pairedKey = key
    var offlineNotSharing = listed("work", online: false, sharing: false)
    offlineNotSharing.pairedKey = key
    let unknown = listed("work", online: nil, sharing: nil)
    let unpairedNotAnswering = listed("work", online: nil, sharing: false)
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let byKey = now.addingTimeInterval(-3_600)
    let byAddress = now.addingTimeInterval(-200_000)
    var facts = PageFacts(
      here: .mac,
      routes: ["work": .tailnet],
      lastOpened: [ListedMac.choiceID(key: key): byKey, "work": byAddress]
    )
    facts.now = now
    facts.calendar = Calendar(identifier: .gregorian)
    let shown = [otherKeyOffline, outOfReach, offlineNotSharing, unknown, unpairedNotAnswering].map { mac in
      page(mac, facts: facts)
    }
    let help = ViewerWords.cantReachBody("work")
    let openedThere = LastOpenedWords.note(byAddress, here: .mac, now: now, calendar: facts.calendar)
    #expect(shown.map(\.badge?.tone) == [.waiting, .ended, nil, nil, .ended])
    #expect(
      shown.map(\.line) == [
        MacWords.otherKey, MacWords.cantReach, MacWords.offlineWakeIt, MacWords.looking, MacWords.cantReach,
      ]
    )
    #expect(shown.map(\.open) == [MacWords.check, MacWords.open, MacWords.open, MacWords.open, MacWords.open])
    #expect(shown.map(\.canOpen) == [true, true, false, true, true])
    #expect(shown.map(\.note) == [nil, help, nil, openedThere, help])
    #expect(shown.map(\.dot) == [nil, nil, nil, nil, nil])
  }

  @Test("a paired Mac opened before it was paired says when it was opened at its address")
  func openedAtAddress() {
    var mac = listed("work")
    mac.pairedKey = KeyHash(bytes: Data("work".utf8))
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    var facts = PageFacts(here: .mac, lastOpened: ["work": now.addingTimeInterval(-3_600)])
    facts.now = now
    facts.calendar = Calendar(identifier: .gregorian)
    let note = LastOpenedWords.note(now.addingTimeInterval(-3_600), here: .mac, now: now, calendar: facts.calendar)
    #expect(page(mac, facts: facts).note == note)
    facts.lastOpened = [:]
    #expect(page(mac, facts: facts).note == MacWords.notOpened(.mac))
  }

  @Test("a Mac opened from here says when it was last opened and where it is reached in one group, not under Open")
  func facts() {
    let studio = PairedMac(name: "Studio", address: "studio.local", key: .sample("Studio"), mayConnectHere: false)
    var mac = listed("Studio", at: "studio.example.ts.net")
    mac.pairedKey = studio.key
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let opened = now.addingTimeInterval(-3_600)
    var facts = PageFacts(here: .mac, openedHere: [mac.id: studio], lastOpened: [mac.choiceID: opened])
    facts.shownAddresses = [mac.id: "studio.example.ts.net"]
    facts.now = now
    facts.calendar = Calendar(identifier: .gregorian)
    let shown = page(mac, facts: facts)
    let value = LastOpenedWords.value(opened, now: now, calendar: facts.calendar)
    #expect(
      shown.facts
        == MacPageFactsState(
          lastOpened: MacWords.lastOpened,
          opened: value,
          address: MacWords.address,
          reachedAt: "studio.example.ts.net"
        )
    )
    #expect(shown.note == nil)
    #expect(page(listed("Mini"), facts: facts).facts == nil)
  }

  @Test("a Mac opened from here says the address it was opened at, not where it is listed, unless its key answered")
  func addressOpenedAt() {
    let studio = PairedMac(name: "Studio", address: "studio.local", key: .sample("Studio"), mayConnectHere: false)
    var away = listed("Studio", at: "away")
    away.address = nil
    away.pairedKey = studio.key
    #expect(page(away, facts: PageFacts(here: .mac, openedHere: [away.id: studio])).facts?.reachedAt == "studio.local")
    var unverified = listed("Studio", at: "studio-2.local")
    unverified.pairedKey = studio.key
    let facts = PageFacts(here: .mac, openedHere: [unverified.id: studio])
    #expect(page(unverified, facts: facts).facts?.reachedAt == "studio.local")
  }
}
