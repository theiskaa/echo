#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HomeListTests {
    @Test("a home in sight moves as a visit ends, and one its page slides off already stands as it is without it")
    func standsAsItIs() {
      let open = PreviewStates.homeOpen
      let left = PreviewStates.home(PreviewStates.homeMacs)
      let moves = [true, false].map { inSight in
        let homes = [(open, inSight), (left, true)].map { home, inSight in
          HomeList(
            home: home,
            chosen: nil,
            oneColumn: true,
            overVisit: false,
            inSight: inSight,
            live: EmptyView(),
            listOverNote: .constant(false)
          ) { _ in }
        }
        return UnseenWindow.moves(homes, size: CGSize(width: PreviewStates.phoneWidth, height: 800))
      }
      #expect(moves == [true, false])
    }
  }
#endif
