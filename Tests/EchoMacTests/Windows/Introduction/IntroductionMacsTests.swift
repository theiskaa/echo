import EchoLink
import EchoTestSupport
import Testing

@testable import EchoMac

@MainActor
struct IntroductionMacsTests {
  private let opened = PairedMac(name: "Work", address: "work.local", key: .sample("work"), mayConnectHere: false)
  private let letIn = PairedMac(name: "Attic", address: nil, key: .sample("attic"), mayConnectHere: true)
  private let phone = PairedMac(
    name: "Phone",
    address: nil,
    key: .sample("phone"),
    mayConnectHere: true,
    device: .iPhone
  )

  private func hasRow(_ directory: MacDirectory, shares: Bool = true) -> Bool {
    !IntroductionMacs(directory, listed: directory.listed, shares: shares).isEmpty
  }

  @Test("a Mac found sharing, one paired, or one that may open this Mac while it is shared makes a row, and no other")
  func rows() {
    var found = MacDirectory(onNetwork: [FoundMac(name: "Studio", address: "studio.local", online: true)])
    #expect(!hasRow(found))
    found.answered("studio.local", with: .sample("studio"))
    #expect(hasRow(found))
    // A visit found nobody there.
    found.fellSilent("studio.local")
    #expect(!hasRow(found))
    #expect(hasRow(MacDirectory(paired: [opened]), shares: false))
    #expect(hasRow(MacDirectory(paired: [letIn])))
    #expect(!hasRow(MacDirectory(paired: [letIn]), shares: false))
    #expect(!hasRow(MacDirectory(paired: [phone])))
    #expect(!hasRow(MacDirectory()))
  }
}
