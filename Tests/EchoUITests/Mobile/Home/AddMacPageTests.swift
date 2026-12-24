#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct AddMacPageTests {
    // How tall the page stands in the sheet for adding a Mac.
    private static func height(_ page: AddMacPageState) -> CGFloat {
      NSHostingController(rootView: AddMacPage(page: page, inSheet: true) { _ in })
        .sizeThatFits(in: CGSize(width: 377, height: 2000))
        .height
    }

    @Test("the sheet with the other ways to add a Mac has the row that scans its code, where the device can scan")
    func scansInTheSheet() {
      var page = PreviewStates.addMacScan
      let scanning = Self.height(page)
      page.scan = nil
      #expect(scanning > Self.height(page))
    }
  }
#endif
