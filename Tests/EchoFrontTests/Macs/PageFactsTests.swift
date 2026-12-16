import EchoLink
import EchoTestSupport
import Testing

@testable import EchoFront

struct PageFactsTests {
  @Test("only a Mac opened from here is among those opened here: not one paired only to open this Mac, nor one found")
  func openedHere() {
    let studio = PairedMac(name: "Studio", address: "studio.local", key: .sample("Studio"), mayConnectHere: false)
    let air = PairedMac(name: "MacBook Air", address: nil, key: .sample("Air"), mayConnectHere: true)
    let directory = MacDirectory(paired: [studio, air])
    let listed = [
      ListedMac(
        id: "studio.local",
        name: "Studio",
        address: "studio.local",
        online: true,
        sharing: true,
        otherKey: false,
        pairedKey: studio.key
      ),
      ListedMac(
        id: "air.local",
        name: "MacBook Air",
        address: "air.local",
        online: true,
        sharing: true,
        otherKey: false,
        pairedKey: air.key
      ),
      ListedMac(id: "mini.local", name: "Mini", address: "mini.local", online: true, sharing: true, otherKey: false),
    ]
    let facts = PageFacts(here: .mac, directory: directory, listed: listed, lastOpened: [:])
    #expect(facts.openedHere == ["studio.local": studio])
  }
}
