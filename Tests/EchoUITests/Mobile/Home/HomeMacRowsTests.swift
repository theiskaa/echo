#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HomeMacRowsTests {
    @Test("a Mac being opened keeps its row, and the spinner turning in it, as it answers at another address")
    func anotherAddress() {
      var home = PreviewStates.home(PreviewStates.homeMacs)
      home.macs[0].action = .busy
      var elsewhere = home
      elsewhere.macs[0].id = "office.example.ts.net"
      let lists = [home, elsewhere].map { home in
        HomeList(
          home: home,
          chosen: nil,
          oneColumn: true,
          overVisit: false,
          inSight: true,
          live: EmptyView(),
          listOverNote: .constant(false)
        ) { _ in }
      }
      let phone = CGSize(width: PreviewStates.phoneWidth, height: 800)
      #expect(UnseenWindow.keeps(NSProgressIndicator.self, in: lists, size: phone))
    }
  }
#endif
