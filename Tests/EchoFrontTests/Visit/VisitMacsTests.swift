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

  @Test("a visit draws a Mac as a Mac whatever its name holds, and an iPad it is made from as an iPad")
  func byKindNotName() {
    let macs = VisitMacs(own: "WorkPhone", id: "", thisDevice: "Studio", looks: MacLooks(), here: .iPad)
    #expect(macs.icon == .laptop)
    #expect(macs.thisDeviceIcon == .iPad)
  }
}
