#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct SidebarTests {
    // Low enough that the last Macs of many are out of the list's sight.
    private static let low = CGSize(width: MainLayout.sidebarWidth, height: 400)

    @Test("a long name of a Mac shows whole in its row")
    func wholeName() {
      let mac = PreviewStates.panelMac("mac", "Alexander’s MacBook Pro", symbol: "laptopcomputer")
      let label = MacRowLabel(symbol: mac.symbol, name: mac.name, detail: mac.detail, dot: nil, isDimmed: false)
      let host = NSHostingController(rootView: label.fixedSize())
      let room = MainLayout.sidebarWidth - (MainLayout.sidebarInset + MainLayout.rowInset) * 2
      #expect(host.sizeThatFits(in: Self.low).width <= room)
    }

    @Test("a warning that comes under This Mac moves the list down, and with Reduce Motion the list is there at once")
    func pushes() {
      for still in [false, true] {
        let warned = sidebars([PreviewStates.sidebarHome, PreviewStates.sidebarNeedsRecording], still: still)
        #expect(UnseenWindow.moves(warned, size: PreviewStates.mainSize) == !still)
      }
    }

    @Test("a Mac that comes moves the rows under it down, and a line that changes fades into the new one")
    func changes() {
      let home = PreviewStates.sidebarHome
      var (fewer, offline) = (home, home)
      fewer.macs.removeFirst()
      offline.macs[0].detail = "Offline"
      #expect(UnseenWindow.moves(sidebars([fewer, home]), size: PreviewStates.mainSize))
      #expect(UnseenWindow.moves(sidebars([home, offline]), size: PreviewStates.mainSize))
    }

    @Test("a Mac's name goes on being typed in the same field as the Mac answers at another address")
    func anotherAddress() {
      let renaming = PreviewStates.sidebarRenaming
      var elsewhere = renaming
      elsewhere.macs[0].id = "office.example.ts.net"
      elsewhere.selected = .mac(elsewhere.macs[0].id)
      elsewhere.editor?.target = .mac(elsewhere.macs[0].id)
      let renamed = sidebars([renaming, elsewhere])
      #expect(UnseenWindow.keeps(NSTextField.self, in: renamed, size: PreviewStates.mainSize))
    }

    @Test("a Mac chosen out of the list's sight is scrolled into it, wherever it answers")
    func scrolls() {
      var first = PreviewStates.sidebarMany
      first.nearby[1].id = "lab.example.ts.net"
      first.selected = nil
      var last = first
      last.selected = .mac(first.nearby[1].id)
      let drawn = UnseenWindow.drawings(sidebars([first, last]), size: Self.low)
      #expect(drawn.count == 2 && drawn.first != drawn.last)
    }

    private func sidebars(_ states: [SidebarState], still: Bool = false) -> [some View] {
      states.map { state in
        Sidebar(state: state) { _ in }
          .environment(\._accessibilityReduceMotion, still)
      }
    }
  }
#endif
