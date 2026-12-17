import EchoFront
import EchoLink
import Foundation
import Testing

@testable import EchoMobile

struct GlanceListTests {
  private let studio = PairedMac(name: "Studio", address: "Studio.local", key: .sample("Studio"), mayConnectHere: false)
  private let work = PairedMac(name: "Work", address: "Work.local", key: .sample("Work"), mayConnectHere: false)

  private func id(_ mac: PairedMac) -> String {
    ListedMac.choiceID(key: mac.key)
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
