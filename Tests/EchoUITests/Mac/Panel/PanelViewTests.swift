#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct PanelViewTests {
    @Test("a Mac being opened keeps its row, and the spinner turning in it, as it answers at another address")
    func anotherAddress() {
      let opening = PreviewStates.panelOpening
      var elsewhere = opening
      elsewhere.macs[0].id = "imac.example.ts.net"
      let panels = [opening, elsewhere].map { state in
        PanelView(state: state, opening: 0, isOpen: true) { _ in }
      }
      #expect(
        UnseenWindow.keeps(NSProgressIndicator.self, in: panels, size: CGSize(width: PanelLayout.width, height: 600))
      )
    }
  }
#endif
