#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct SharingPageTests {
    @Test("a warning that comes under a switch moves Permissions down, and with Reduce Motion they are there at once")
    func pushes() {
      var warned = PreviewStates.settingsSharing
      warned.shareProblem = PreviewStates.settingsWarnings.shareProblem
      for still in [false, true] {
        let pages = [PreviewStates.settingsSharing, warned].map { state in
          SharingPage(state: state) { _ in }
            .environment(\._accessibilityReduceMotion, still)
        }
        #expect(UnseenWindow.moves(pages, size: PreviewStates.mainSize) == !still)
      }
    }
  }
#endif
