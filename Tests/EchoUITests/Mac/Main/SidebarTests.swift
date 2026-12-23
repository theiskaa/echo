#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct SidebarTests {
    @Test("a warning that comes under This Mac moves the list down, and with Reduce Motion the list is there at once")
    func pushes() {
      for still in [false, true] {
        let sidebars = [PreviewStates.sidebarHome, PreviewStates.sidebarNeedsRecording].map { state in
          Sidebar(state: state) { _ in }
            .environment(\._accessibilityReduceMotion, still)
        }
        #expect(UnseenWindow.moves(sidebars, size: PreviewStates.mainSize) == !still)
      }
    }
  }
#endif
