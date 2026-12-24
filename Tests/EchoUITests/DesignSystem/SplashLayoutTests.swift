#if os(iOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  struct SplashLayoutTests {
    @Test("the mark grows with the room: Duo's cover, an iPhone, Duo inside, then any iPad either way round")
    func unitByRoom() {
      let rooms: [(CGFloat, CGFloat, CGFloat)] = [
        (466, 678, 1.8), (402, 874, 1.9), (951, 669, 2.2), (1180, 820, 2.4), (820, 1180, 2.4), (1133, 744, 2.4),
      ]
      for (width, height, unit) in rooms {
        #expect(SplashLayout.unit(in: CGSize(width: width, height: height)) == unit)
      }
    }
  }
#endif
