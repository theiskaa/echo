#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct ThisMacPageTests {
    @Test("a warning that comes under a switch moves New Devices down, and with Reduce Motion they are there at once")
    func pushes() {
      var warned = PreviewStates.settingsThisMac
      warned.shareProblem = PreviewStates.settingsCantShare.shareProblem
      for still in [false, true] {
        let pages = [PreviewStates.settingsThisMac, warned].map { state in
          ThisMacPage(state: state) { _ in }
            .environment(\._accessibilityReduceMotion, still)
        }
        #expect(UnseenWindow.moves(pages, size: PreviewStates.mainSize) == !still)
      }
    }
  }
#endif
