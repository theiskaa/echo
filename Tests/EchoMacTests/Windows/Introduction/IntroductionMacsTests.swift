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

  private func macs(_ directory: MacDirectory, shares: Bool = true) -> IntroductionMacs {
    IntroductionMacs(directory, listed: directory.listed, shares: shares)
  }

  private func hasRow(_ directory: MacDirectory, shares: Bool = true) -> Bool {
    !macs(directory, shares: shares).isEmpty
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

  @Test("one a visit found nobody at is looked for again though another has a row, until a look has asked it")
  func silent() {
    let names = ["studio", "office"]
    var directory = MacDirectory(
      onNetwork: names.map { FoundMac(name: $0, address: "\($0).local", online: true) }
    )
    for name in names {
      directory.answered("\(name).local", with: .sample(name))
    }
    #expect(!macs(directory).hasSilent)
    directory.fellSilent("studio.local")
    let left = macs(directory)
    #expect(left.found.map(\.name) == ["office"])
    #expect(left.hasSilent)
    directory.answered("studio.local", with: nil)
    #expect(!macs(directory).hasSilent)
  }
}
