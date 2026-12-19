import EchoModel
import Testing

@testable import EchoFront

@MainActor
struct VisitMacsTests {
  @Test("a visit names and draws the other Mac as chosen for it, keeps its own name for pairing, and draws this Mac's")
  func chosen() {
    var looks = MacLooks()
    looks.keep(MacLook(name: "Desk", icon: .macMini), for: "key AAAA")
    looks.thisDevice = MacLook(icon: .macPro)
    let macs = VisitMacs(own: "Office", id: "key AAAA", thisDevice: "Home", looks: looks, here: .mac)
    let shown = VisitMacs(
      name: "Desk",
      ownName: "Office",
      icon: .macMini,
      thisDevice: "Home",
      thisDeviceIcon: .macPro,
      here: .mac
    )
    #expect(macs == shown)
  }
}
