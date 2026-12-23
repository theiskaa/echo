#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct PanelViewTests {
    @Test("a Mac that answers at another address stays as it is in its row, with nothing fading out or in")
    func anotherAddress() {
      var elsewhere = PreviewStates.panelInUse
      elsewhere.macs[1].id = "studio.example.ts.net"
      let panels = [PreviewStates.panelInUse, elsewhere].map { state in
        PanelView(state: state, opening: 0) { _ in }
      }
      #expect(UnseenWindow.keeps(panels, size: CGSize(width: PanelLayout.width, height: 600)))
    }
  }
#endif
