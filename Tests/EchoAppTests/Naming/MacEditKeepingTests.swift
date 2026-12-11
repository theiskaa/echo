import EchoFront
import EchoUI
import Testing

@testable import EchoApp

@MainActor
struct MacEditKeepingTests {
  @Test("saving another Mac's draft keeps it by the Mac's key, and this Mac's as this Mac's")
  func keeping() {
    var other = MacEdit(.other(id: "key AAAA"), place: .onPage, own: "isswork", look: MacLook())
    other.change(.name("Desk"))
    #expect(other.keeping == .keepLook(MacLook(name: "Desk"), id: "key AAAA"))
    let thisDevice = MacEdit(.thisDevice, place: .onRow, own: "Studio", look: MacLook(icon: .macMini))
    #expect(thisDevice.keeping == .keepThisMacLook(MacLook(icon: .macMini)))
  }
}
