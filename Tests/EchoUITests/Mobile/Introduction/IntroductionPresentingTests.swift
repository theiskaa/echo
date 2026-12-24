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

    @Test("what is under the introduction is told so, and nothing there goes on moving unseen")
    func tellsWhatIsUnderIt() throws {
      let looking = try #require(PreviewStates.mobileIntroductions.first { $0.name == "intro-looking" })
      var told: [Bool] = []
      for page in [nil, looking.state] {
        let window = EnvironmentReader(\.isUnderIntroduction) { told.append($0) }
          .modifier(IntroductionPresenting(page: page, toPicture: false) { _ in })
        let host = NSHostingView(rootView: window)
        host.frame = CGRect(origin: .zero, size: PreviewStates.introductionRooms[0].size)
        host.layoutSubtreeIfNeeded()
      }
      #expect(told.first == false)
      #expect(told.last == true)
    }
  }
#endif
