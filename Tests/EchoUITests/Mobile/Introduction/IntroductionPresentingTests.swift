#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct IntroductionPresentingTests {
    // Where the splash would land over a window with a live Mac's dot, too low for a page over it to have a mark.
    private func landing(under page: MobileIntroductionState?) -> SplashLanding? {
      let room = PreviewStates.introductionRooms[0].size
      let landings = SplashLandings()
      let window = StateDot(color: Colors.live)
        .environment(\.splashLandsOnDot, true)
        .frame(width: room.width, height: room.height)
        .modifier(IntroductionPresenting(page: page, toPicture: false) { _ in })
        .environment(\.splashLandings, landings)
      let host = NSHostingView(rootView: window)
      host.frame = CGRect(origin: .zero, size: room)
      host.layoutSubtreeIfNeeded()
      landings.open(in: host.frame)
      return landings.landing
    }

    @Test("under the introduction nothing offers the splash a place to land, as none of it can be seen")
    func offersNothing() throws {
      let looking = try #require(PreviewStates.mobileIntroductions.first { $0.name == "intro-looking" })
      #expect(landing(under: looking.state) == nil)
      #expect(landing(under: nil)?.kind == .live)
    }
  }
#endif
