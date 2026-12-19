import EchoModel
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct MacIconDeviceTests {
  @Test("what a device said it is beats its name: an iPad called Studio is an iPad, a Mac called Studio's iPad a Mac")
  func statedBeatsName() {
    #expect(MacIcon.shown(.iPad, named: "Studio") == .iPad)
    #expect(MacIcon.shown(.iPhone, named: "Kaan's MacBook") == .iPhone)
    #expect(MacIcon.shown(.mac, named: "Studio’s iPad") == .macStudio)
    #expect(MacIcon.shown(.mac, named: "WorkPhone") == .laptop)
  }

  @Test("a Mac is drawn as the kind of Mac its name suggests, and a device that never said is guessed by its name")
  func macByName() {
    #expect(MacIcon.shown(.mac, named: "mini-2") == .macMini)
    #expect(MacIcon.shown(.mac, named: "Office") == .laptop)
    #expect(MacIcon.shown(nil, named: "Maya's iPad") == .iPad)
    #expect(MacIcon.shown(nil, named: "Studio") == .macStudio)
  }

  @Test("an icon the person chose stays over what the device said it is")
  func chosenStays() {
    let chosen = MacLook(icon: .iMac)
    let automatic = MacLook()
    #expect(chosen.shownIcon(own: "Studio", device: .iPad) == .iMac)
    #expect(automatic.shownIcon(own: "Studio", device: .iPad) == .iPad)
  }
}
