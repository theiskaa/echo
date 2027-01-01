import EchoModel
import Foundation
import Testing

struct ScanSheetStateTests {
  private func sheet(camera: Bool = true, note: String? = nil, nameAsks: Int = 0) -> ScanSheetState {
    let page = AddMacPageState(
      title: "",
      scan: nil,
      seenAs: nil,
      nearby: "",
      macs: [],
      pair: "",
      localNetwork: nil,
      tailscale: "",
      tailscaleExample: "",
      typed: "",
      canPairTyped: false,
      typeHelp: "",
      before: "",
      getEcho: "",
      site: "",
      share: "",
      link: nil
    )
    let aim = AttributedString(localized: "Open **Echo’s menu**.")
    return ScanSheetState(title: "", close: "", camera: camera, aim: aim, note: note, nameAsks: nameAsks, page: page)
  }

  @Test("without the camera the sheet shows the other ways to add a Mac, but the field alone once a name is asked for")
  func shows() {
    let shown = [sheet(), sheet(nameAsks: 1), sheet(camera: false), sheet(camera: false, nameAsks: 1)]
    #expect(shown.map(\.showsOtherWays) == [false, false, true, false])
    #expect(shown.map(\.showsName) == [false, true, false, true])
  }

  @Test("what was wrong with the last read stands in the place of how to scan, as it is written")
  func noteTakesTheStep() {
    #expect(sheet().step == sheet().aim)
    let noted = sheet(note: "That isn’t an *Echo* code.").step
    #expect(String(noted.characters) == "That isn’t an *Echo* code.")
    #expect(noted.runs.allSatisfy { $0.inlinePresentationIntent == nil })
  }
}
