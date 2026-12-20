import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront

/// What a read of the paired list changes: the directory, and the names chosen at an address before pairing.
@MainActor
struct MacSearchPairedTests {
  private let work = PairedMac(name: "work", address: "work.local", key: .sample("work"), mayConnectHere: false)

  private func search() -> MacSearch {
    MacSearch(nearby: Nearby { [] }, tailnet: Tailnet { [] }, ask: { _, _, _ in .noAnswer })
  }

  @Test("a read lists the paired Macs, and gives a Mac the name chosen at its address by its key")
  func adopts() {
    let search = search()
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: "work.local")
    let adopted = search.read(paired: [work], looks: looks)
    #expect(search.directory.paired == [work])
    #expect(adopted?.look(of: work) == MacLook(name: "Desk"))
    #expect(adopted?.look("work.local") == MacLook())
  }

  @Test("a read that changes no look gives none back, so nothing is written")
  func unchanged() {
    let search = search()
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk"), for: work.choiceID)
    #expect(search.read(paired: [work], looks: looks) == nil)
    #expect(search.read(paired: [], looks: MacLooks()) == nil)
    #expect(search.directory.paired.isEmpty)
  }
}
