import EchoFront
import EchoLink
import EchoUI
import Foundation
import Testing

@testable import EchoMobile

struct GlanceListTests {
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
  private let work = PairedMac(name: "Work", address: "Work.local", key: .sample("Work"), mayConnectHere: false)
  private let mini = PairedMac(name: "Mini", address: "Mini.local", key: .sample("Mini"), mayConnectHere: false)

  private func id(_ mac: PairedMac) -> String {
    ListedMac.choiceID(key: mac.key)
  }

  @Test("a Mac shows the name and icon chosen here")
  func chosenLook() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .iMac), for: id(studio))
    let macs = GlanceList.macs(paired: [studio], looks: looks, lastOpened: [:])
    #expect(macs == [GlanceMac(id: id(studio), name: "Desk", symbol: MacIcon.iMac.symbol)])
  }

  @Test("a Mac with no name chosen shows its own, with the icon its name suggests")
  func ownLook() {
    let macs = GlanceList.macs(paired: [studio], looks: MacLooks(), lastOpened: [:])
    #expect(macs == [GlanceMac(id: id(studio), name: "Studio", symbol: MacIcon.macStudio.symbol)])
  }

  @Test("a Mac's id is its choice id, so an ask names the Mac a row of the window does")
  func ids() {
    let macs = GlanceList.macs(paired: [studio, work], looks: MacLooks(), lastOpened: [:])
    #expect(macs.map(\.id) == [id(studio), id(work)])
  }

  @Test("the Mac opened last comes first, and the rest keep the order they were paired in")
  func order() {
    let opened = [
      id(studio): Date(timeIntervalSinceReferenceDate: 100),
      id(mini): Date(timeIntervalSinceReferenceDate: 300),
    ]
    let macs = GlanceList.macs(paired: [studio, work, mini], looks: MacLooks(), lastOpened: opened)
    #expect(macs.map(\.name) == ["Mini", "Studio", "Work"])
  }

  @Test("with no Mac opened yet the Macs keep the order they were paired in")
  func noneOpened() {
    let macs = GlanceList.macs(paired: [studio, work, mini], looks: MacLooks(), lastOpened: [:])
    #expect(macs.map(\.name) == ["Studio", "Work", "Mini"])
  }

  @Test("a Mac opened before it was paired, kept by its address, or since forgotten is never the one opened last")
  func openedElsewhere() {
    let opened = [
      "Work.local": Date(timeIntervalSinceReferenceDate: 900),
      ListedMac.choiceID(key: .sample("Gone")): Date(timeIntervalSinceReferenceDate: 800),
      id(studio): Date(timeIntervalSinceReferenceDate: 100),
    ]
    #expect(GlanceList.recent(of: [id(work), id(studio)], lastOpened: opened) == id(studio))
    #expect(GlanceList.recent(of: [], lastOpened: opened) == nil)
  }
}
