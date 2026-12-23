#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HomeMacRowsTests {
    @Test("a Mac that answers at another address stays as it is in its row, with nothing fading out or in")
    func anotherAddress() {
      let home = PreviewStates.home(PreviewStates.homeMacs)
      var elsewhere = home
      elsewhere.macs[0].id = "office.example.ts.net"
      let lists = [home, elsewhere].map { home in
        HomeList(
          home: home,
          chosen: nil,
          oneColumn: true,
          overVisit: false,
          inSight: true,
          live: EmptyView()
        ) { _ in }
      }
      #expect(UnseenWindow.keeps(lists, size: CGSize(width: PreviewStates.phoneWidth, height: 800)))
    }
  }
#endif
