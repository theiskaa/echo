#if os(macOS)
  import Testing

  @testable import EchoUI

  struct WarningRowStateTitleTests {
    @Test("a problem's first sentence is the title of its row, and all that follows it stands under that")
    func sentences() {
      let problem = PreviewStates.cantListen
      #expect(problem.title == "Sharing couldn't start")
      #expect(problem.detail == "Quit other copies of Echo.")
      let alone = WarningRowState(text: "Reopening…", action: nil)
      #expect(alone.title == "Reopening…")
      #expect(alone.detail == nil)
    }
  }
#endif
