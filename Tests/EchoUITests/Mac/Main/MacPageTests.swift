#if os(macOS)
  import Testing

  @testable import EchoUI

  @MainActor
  struct MacPageTests {
    @Test("choosing another Mac shows its page as it is at once, with nothing moving into place")
    func choosing() {
      let pages = [PreviewStates.sharingPage, PreviewStates.offlinePage].map { state in
        MacPage(page: state) { _ in }
      }
      let chosen = UnseenWindow.drawings(pages, size: PreviewStates.mainSize)
      let fresh = UnseenWindow.drawings(pages.suffix(1), size: PreviewStates.mainSize)
      #expect(chosen.count == 2 && chosen.last == fresh.last)
    }

    @Test("a Mac that answers at another address keeps its page, whose line changes in place, and what is open on it")
    func keeping() {
      var elsewhere = PreviewStates.sharingPage
      elsewhere.id = "studio.example.ts.net"
      elsewhere.line = PreviewStates.offlinePage.line
      let pages = [PreviewStates.sharingPage, elsewhere].map { state in
        MacPage(page: state) { _ in }
      }
      #expect(UnseenWindow.moves(pages, size: PreviewStates.mainSize))
    }
  }
#endif
