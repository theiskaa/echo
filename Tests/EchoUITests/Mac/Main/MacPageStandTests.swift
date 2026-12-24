#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct MacPageStandTests {
    @Test("a Mac's page is centred as if it held all it may, and in a low card starts near the top")
    func top() {
      let height = MainLayout.pageHeight + MainLayout.pageLift + 200
      #expect(MacPageStand.top(in: height) == 100)
      #expect(MacPageStand.top(in: MainLayout.leastSize.height) == MainLayout.pageTop)
    }

    @Test(
      "a page asks for all its height, so a card too low for it scrolls, and none asks for more than the most it is"
    )
    func asksForItsHeight() {
      let heights = [PreviewStates.sharingPage, PreviewStates.notSharingPage].map { page in
        let page = MacPage(page: page) { _ in }
        let host = NSHostingController(rootView: page.fixedSize(horizontal: false, vertical: true))
        return host.sizeThatFits(in: CGSize(width: 640, height: 640)).height - MainLayout.pageTop * 2
      }
      #expect(abs(heights[0] - MainLayout.pageHeight) <= 2)
      #expect(heights[1] > MainLayout.pageDevice.height && heights[1] < heights[0])
    }
  }
#endif
