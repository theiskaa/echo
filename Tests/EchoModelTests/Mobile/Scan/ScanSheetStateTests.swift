import EchoModel
import Foundation
import Testing

struct ScanSheetStateTests {
  private func sheet(note: String?) -> ScanSheetState {
    let page = AddMacPageState(
      title: "",
      scan: nil,
      seenAs: nil,
      groups: [],
      pair: "",
      localNetwork: nil,
      openSettings: "",
      elsewhere: "",
      tailscale: "",
      typed: "",
      canPairTyped: false,
      before: "",
      getEcho: "",
      site: "",
      share: "",
      link: nil
    )
    let aim = AttributedString(localized: "Open **Echo's menu**.")
    return ScanSheetState(title: "", close: "", camera: true, aim: aim, note: note, page: page)
  }

  @Test("what was wrong with the last read stands in the place of how to scan, as it is written")
  func noteTakesTheStep() {
    #expect(sheet(note: nil).step == sheet(note: nil).aim)
    let noted = sheet(note: "That isn't an *Echo* code.").step
    #expect(String(noted.characters) == "That isn't an *Echo* code.")
    #expect(noted.runs.allSatisfy { $0.inlinePresentationIntent == nil })
  }
}
