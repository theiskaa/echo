import EchoLink
import EchoModel
import Foundation
import Testing

@testable import EchoFront

struct MacRowPresenterTests {
  private func rows(_ macs: [ListedMac], opening: String? = nil, visiting: String? = nil) -> [PanelMac] {
    macs.map { MacRowPresenter.row($0, look: MacLook(), opening: opening, visiting: visiting) }
  }

  private func listed(
    _ name: String,
    at address: String,
    online: Bool? = true,
    sharing: Bool? = true,
    otherKey: Bool = false
  ) -> ListedMac {
    ListedMac(id: address, name: name, address: address, online: online, sharing: sharing, otherKey: otherKey)
  }

  @Test("a paired Mac's row goes by its key, so it is the same row as a look finds the Mac at another address")
  func sameRow() {
    let addresses = ["studio.local", "studio.example.ts.net"]
    let macs = addresses.map { address in
      var mac = listed("Studio", at: address)
      mac.pairedKey = KeyHash(bytes: Data("Studio".utf8))
      return mac
    }
    let shown = rows(macs)
    #expect(shown.map(\.id) == addresses)
    #expect(Set(shown.map(\.choiceID)).count == 1)
  }

  @Test("the Mac being opened shows Connecting with a spinner until its picture shows")
  func opening() {
    let mac = listed("work", at: "work.ts.net")
    #expect(rows([mac], opening: "work.ts.net").first?.reach == .opening)
    #expect(rows([mac]).first?.reach == .open)
  }

  @Test("a Mac with phone or iPad in its name is drawn as a Mac")
  func namedLikeAPhone() {
    let shown = rows([listed("Persephone’s MacBook Pro", at: "a"), listed("iPad Studio", at: "b")])
    #expect(shown.map(\.symbol) == [MacIcon.laptop.symbol, MacIcon.macStudio.symbol])
  }

  @Test("a Mac offline is dimmed and can't be opened; one not sharing can't be opened; one not yet asked can")
  func reach() {
    let shown = rows([
      listed("air", at: "air", online: false, sharing: nil),
      listed("studio", at: "studio", sharing: false),
      listed("mini", at: "mini"),
      listed("new", at: "new", sharing: nil),
    ])
    #expect(shown.map(\.detail) == [MacWords.offline, MacWords.notSharing, MacWords.sharing, MacWords.looking])
    #expect(shown.map(\.reach) == [.closed, .closed, .open, .open])
    #expect(shown.map(\.isDimmed) == [true, false, false, false])
    #expect(shown.map(\.dot) == [nil, nil, .live, nil])
  }

  @Test("a Mac not sharing or offline says on hover what would open it, and still can't be opened")
  func hints() {
    let shown = rows([
      listed("air", at: "air", online: false, sharing: nil),
      listed("Studio", at: "studio", sharing: false),
      listed("mini", at: "mini"),
    ])
    let hints = [MacWords.offlineHint, MacWords.turnOnSharing, MacWords.sharing]
    #expect(shown.map { $0.detail(hovering: true) } == hints)
    #expect(shown.map { $0.detail(hovering: false) } == [MacWords.offline, MacWords.notSharing, MacWords.sharing])
    #expect(shown.map(\.canOpen) == [false, false, true])
  }

  @Test("a paired Mac nothing lists and that didn't answer reads Can't reach and can be opened")
  func outOfReach() {
    var mac = listed("Studio", at: "Studio.local", online: nil, sharing: false)
    mac.pairedKey = KeyHash(bytes: Data("Studio".utf8))
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: nil, visiting: nil)
    #expect(row.detail == MacWords.cantReach)
    #expect(row.canOpen)
    #expect(!row.isDimmed)
    let facts = PageFacts(here: .mac)
    let page = MacPagePresenter.page(mac, row: row, facts: facts, opening: nil, edit: nil)
    #expect(page.line == MacWords.cantReach)
    #expect(page.open == MacWords.open)
    #expect(page.canOpen)
  }

  @Test("a Mac the tailnet shows online that didn't answer still reads Not sharing")
  func onlineNotSharing() {
    var mac = listed("Studio", at: "studio.ts.net", online: true, sharing: false)
    mac.pairedKey = KeyHash(bytes: Data("Studio".utf8))
    let row = MacRowPresenter.row(mac, look: MacLook(), opening: nil, visiting: nil)
    #expect(row.detail == MacWords.notSharing)
    #expect(!row.canOpen)
  }

  @Test("a Mac with another key shows a caution and Check…")
  func otherKey() {
    let row = rows([listed("work", at: "work.ts.net", otherKey: true)]).first
    #expect(row?.detail == MacWords.otherKey)
    #expect(row?.dot == .caution)
    #expect(row?.open == MacWords.check)
    #expect(row?.reach == .open)
  }

  @Test("while a Mac is open its row says it is open here, and every other open row says Switch")
  func visiting() {
    let macs = [listed("Studio", at: "studio"), listed("mini", at: "mini"), listed("new", at: "new", sharing: nil)]
    let open = rows(macs, visiting: "studio")
    #expect(open.map(\.detail) == [MacWords.openHere, MacWords.sharing, MacWords.looking])
    #expect(open.map(\.dot) == [.open, .live, nil])
    #expect(open.map(\.open) == [MacWords.show, MacWords.switchTo, MacWords.switchTo])
    #expect(open.map(\.reach) == [.open, .open, .open])
    let alone = rows(macs)
    #expect(alone.map(\.open) == [MacWords.open, MacWords.open, MacWords.open])
    let connecting = rows(macs, opening: "studio", visiting: "studio").first
    #expect(connecting?.reach == .opening)
  }

  @Test("a Mac's row shows the name and icon chosen for it")
  func chosenLook() {
    let mac = listed("Office", at: "office.local")
    let row = MacRowPresenter.row(mac, look: MacLook(name: "Desk", icon: .iMac), opening: nil, visiting: nil)
    #expect(row.name == "Desk")
    #expect(row.symbol == MacIcon.iMac.symbol)
  }

  @Test("where facts conflict, the row takes being opened, open here, another key, offline, out of reach, then sharing")
  func conflicts() {
    let key = KeyHash(bytes: Data("work".utf8))
    var otherKeyOffline = listed("work", at: "work", online: false, sharing: nil, otherKey: true)
    otherKeyOffline.pairedKey = key
    var outOfReach = listed("work", at: "work", online: nil, sharing: false)
    outOfReach.pairedKey = key
    var offlineNotSharing = listed("work", at: "work", online: false, sharing: false)
    offlineNotSharing.pairedKey = key
    let unknown = listed("work", at: "work", online: nil, sharing: nil)
    let unpairedNotAnswering = listed("work", at: "work", online: nil, sharing: false)
    let cases: [(ListedMac, String?, String?)] = [
      (otherKeyOffline, nil, nil),
      (outOfReach, nil, nil),
      (offlineNotSharing, nil, nil),
      (unknown, nil, nil),
      (unpairedNotAnswering, nil, nil),
      (otherKeyOffline, "work", nil),
      (otherKeyOffline, nil, "work"),
      (offlineNotSharing, "work", "work"),
    ]
    let shown = cases.map { mac, opening, visiting in
      MacRowPresenter.row(mac, look: MacLook(), opening: opening, visiting: visiting)
    }
    #expect(
      shown.map(\.detail) == [
        MacWords.otherKey, MacWords.cantReach, MacWords.offline, MacWords.looking, MacWords.cantReach,
        MacWords.connecting, MacWords.openHere, MacWords.connecting,
      ]
    )
    #expect(shown.map(\.dot) == [.caution, nil, nil, nil, nil, nil, .open, nil])
    #expect(shown.map(\.hint) == [nil, nil, MacWords.offlineHint, nil, nil, nil, nil, nil])
    #expect(shown.map(\.reach) == [.open, .open, .closed, .open, .open, .opening, .open, .opening])
    #expect(
      shown.map(\.open) == [
        MacWords.check, MacWords.open, MacWords.open, MacWords.open, MacWords.open, MacWords.open, MacWords.show,
        MacWords.open,
      ]
    )
    #expect(shown.map(\.isDimmed) == [true, false, true, false, false, true, true, true])
  }

  @Test("the rows keep each Mac with its own row, in the order listed")
  func rowsKeepTheirMacs() {
    let macs = [listed("Studio", at: "studio", sharing: false), listed("mini", at: "mini")]
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: "mini")
    let shown = MacRowPresenter.rows(macs, looks: looks, opening: nil, visiting: "mini")
    #expect(shown.map(\.mac) == macs)
    #expect(
      shown.map(\.row)
        == macs.map {
          MacRowPresenter.row($0, look: looks.look(of: $0), opening: nil, visiting: "mini")
        }
    )
    #expect(shown.map(\.row.name) == ["Studio", "Desk"])
  }

  @Test("a paired Mac is drawn as the kind it said it is, whatever its name says, and an icon chosen still wins")
  func drawnAsItsKind() {
    var mac = listed("Studio’s iPad", at: "studio.local")
    mac.device = .mac
    #expect(rows([mac]).first?.symbol == MacIcon.macStudio.symbol)
    let chosen = MacLook(icon: .iPad)
    #expect(MacRowPresenter.row(mac, look: chosen, opening: nil, visiting: nil).symbol == MacIcon.iPad.symbol)
  }
}
