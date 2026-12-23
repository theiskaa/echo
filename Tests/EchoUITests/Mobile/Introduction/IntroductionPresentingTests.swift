#if os(macOS)
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct IntroductionPresentingTests {
    // Where the splash would land over a window with a live Mac's dot, with a page over it that has no mark, or none.
    private func landing(under page: MobileIntroductionState?) -> SplashLanding? {
      let room = CGSize(width: 402, height: 874)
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
      let bare = PreviewStates.variant(looking.state) { $0.frame.mark = .hidden }
      #expect(landing(under: bare) == nil)
      #expect(landing(under: nil)?.kind == .live)
    }
  }
#endif
