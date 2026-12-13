import EchoLink
import EchoWire
import Testing

@testable import EchoViewer

struct FetchReportTests {
  @Test("a fetch's end is logged by a fixed word, never by the name of what was copied or where it went")
  func loggedWithoutNames() throws {
    let landed = FetchReport.Stage.ended(.landed(FileLanding(outcome: .onClipboard, name: "salary.pdf")))
    let placement = try #require(DragPlacement(folder: "Secret plans", first: "salary.pdf", placed: 1, asked: 1))
    let lines = [landed.logged, FetchReport.Stage.placed(placement).logged]
    #expect(lines == ["landed, onClipboard", "placed"])
  }
}
