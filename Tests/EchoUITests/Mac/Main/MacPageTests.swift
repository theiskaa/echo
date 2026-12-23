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
  }
#endif
