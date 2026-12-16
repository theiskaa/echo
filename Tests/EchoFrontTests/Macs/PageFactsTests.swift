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

  @Test("a Mac opened from here is said to be where its key answered, else where it was opened, never by name alone")
  func shownAddresses() {
    let studio = PairedMac(
      name: "Studio",
      address: "studio.example.ts.net",
      key: .sample("Studio"),
      mayConnectHere: false
    )
    let air = PairedMac(name: "MacBook Air", address: "air.example.ts.net", key: .sample("Air"), mayConnectHere: false)
    var directory = MacDirectory(
      paired: [studio, air],
      onNetwork: [
        FoundMac(name: "Studio", address: "studio.local", online: true),
        FoundMac(name: "MacBook Air", address: "air.local", online: true),
      ]
    )
    directory.answered("studio.local", with: studio.key)
    let facts = PageFacts(here: .mac, directory: directory, listed: directory.listed, lastOpened: [:])
    let byName = Dictionary(directory.listed.map { ($0.name, $0.id) }, uniquingKeysWith: { first, _ in first })
    #expect(facts.shownAddresses[byName["Studio"] ?? ""] == "studio.local")
    #expect(facts.shownAddresses[byName["MacBook Air"] ?? ""] == "air.example.ts.net")
  }
}
